//
//  WakeAlarmView.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import SwiftData
import SwiftUI

struct WakeAlarmView: View {
    private let notificationScheduler: any NotificationScheduler
    private let calendar: Calendar

    @Environment(\.modelContext) private var modelContext
    @Query private var settingsRows: [AppSettings]
    @State private var statusMessage = L10n.string("wake.alarm.prediction.note")
    @State private var selectedResult: WakeAlarmScoreResult?
    @State private var isLoading = false

    init(
        notificationScheduler: any NotificationScheduler = LiveNotificationScheduler(),
        calendar: Calendar = .current
    ) {
        self.notificationScheduler = notificationScheduler
        self.calendar = calendar
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(statusMessage)
                        .foregroundStyle(.secondary)
                }

                Section(L10n.key("wake.alarm.range.section")) {
                    DatePicker(L10n.key("wake.alarm.range.start"), selection: wakeStartBinding, displayedComponents: .hourAndMinute)
                    DatePicker(L10n.key("wake.alarm.range.end"), selection: wakeEndBinding, displayedComponents: .hourAndMinute)
                }

                Section(L10n.key("wake.alarm.selected.section")) {
                    if let selectedResult {
                        LabeledContent(L10n.key("wake.alarm.recommended.time"), value: selectedResult.selectedDate.formatted(date: .abbreviated, time: .shortened))
                        LabeledContent(L10n.key("wake.alarm.candidate.count"), value: "\(selectedResult.candidates.count)")
                        Text(reasonText(for: selectedResult))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        LabeledContent(L10n.key("wake.alarm.recommended.time"), value: "-")
                    }

                    Button(L10n.key("wake.alarm.calculate.button")) {
                        selectedResult = makeWakeAlarmResult()
                    }
                }

                if let selectedResult {
                    Section(L10n.key("wake.alarm.analysis.section")) {
                        WakeAlarmScoreChart(result: selectedResult)
                            .frame(height: 180)

                        WakeAlarmScoreLegend()

                        ForEach(topCandidates(from: selectedResult)) { candidate in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(candidate.date.formatted(date: .omitted, time: .shortened))
                                        .font(.headline)
                                    Spacer()
                                    Text(scoreText(candidate.score))
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(candidate.date == selectedResult.selectedDate ? Color.accentColor : Color.secondary)
                                }

                                LabeledContent(L10n.key("wake.alarm.analysis.rem.proximity"), value: scoreText(candidate.remProximityScore))
                                LabeledContent(L10n.key("wake.alarm.analysis.later.preference"), value: scoreText(candidate.progressScore))
                            }
                            .font(.caption)
                        }
                    }
                }

                Section {
                    Button(L10n.key("wake.alarm.authorization.button")) {
                        requestAuthorization()
                    }
                    .disabled(isLoading)

                    Button(L10n.key("wake.alarm.schedule.button")) {
                        scheduleWakeAlarm()
                    }
                    .disabled(isLoading)

                    Button(L10n.key("wake.alarm.cancel.button"), role: .destructive) {
                        cancelWakeAlarm()
                    }
                    .disabled(isLoading)
                }
            }
            .navigationTitle(L10n.key("wake.alarm.title"))
            .task {
                ensureSettings()
                selectedResult = makeWakeAlarmResult()
            }
        }
    }

    private var settings: AppSettings? {
        settingsRows.first
    }

    private var wakeStartBinding: Binding<Date> {
        Binding(
            get: { dateForMinutes(settings?.wakeAlarmStartMinutesAfterMidnight ?? (6 * 60 + 30)) },
            set: { date in
                let settings = ensureSettings()
                settings.wakeAlarmStartMinutesAfterMidnight = minutesAfterMidnight(from: date)
                selectedResult = makeWakeAlarmResult()
            }
        )
    }

    private var wakeEndBinding: Binding<Date> {
        Binding(
            get: { dateForMinutes(settings?.wakeAlarmEndMinutesAfterMidnight ?? (7 * 60 + 30)) },
            set: { date in
                let settings = ensureSettings()
                settings.wakeAlarmEndMinutesAfterMidnight = minutesAfterMidnight(from: date)
                selectedResult = makeWakeAlarmResult()
            }
        )
    }

    private func requestAuthorization() {
        Task {
            await runNotificationAction {
                let isGranted = try await notificationScheduler.requestAuthorization()
                statusMessage = isGranted
                    ? L10n.string("wake.alarm.authorization.granted")
                    : L10n.string("wake.alarm.authorization.denied")
            }
        }
    }

    private func scheduleWakeAlarm() {
        Task {
            await runNotificationAction {
                let result = selectedResult ?? makeWakeAlarmResult()
                guard let result else {
                    statusMessage = L10n.string("wake.alarm.invalid.range")
                    return
                }

                let request = try await notificationScheduler.scheduleWakeAlarmNotification(on: result.selectedDate)
                ensureSettings().wakeAlarmEnabled = true
                statusMessage = L10n.string(
                    "wake.alarm.schedule.success",
                    request.fireDate.formatted(date: .abbreviated, time: .shortened)
                )
            }
        }
    }

    private func cancelWakeAlarm() {
        Task {
            await runNotificationAction {
                await notificationScheduler.cancelPendingWakeAlarmNotifications()
                ensureSettings().wakeAlarmEnabled = false
                statusMessage = L10n.string("wake.alarm.cancel.success")
            }
        }
    }

    @MainActor
    private func runNotificationAction(_ action: @escaping () async throws -> Void) async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await action()
            try? modelContext.save()
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func makeWakeAlarmResult() -> WakeAlarmScoreResult? {
        let targetSleepStart = RemCueSchedule.nextTargetSleepStart(calendar: calendar)
        let window = wakeWindow(after: targetSleepStart)
        let predictedCueDates = RemCueSchedule.predictedCueDates(targetSleepStart: targetSleepStart)
        let summary = SleepPatternSummary(
            analyzedSessionCount: 0,
            globalFirstRemOffsetMinutes: 90,
            globalRemCycleMinutes: 90,
            weekdayFirstRemOffsetMinutes: nil,
            weekdayRemCycleMinutes: nil,
            weekdaySessionCount: 0,
            finalFirstRemOffsetMinutes: 90,
            finalRemCycleMinutes: 90,
            predictedRemCueDates: predictedCueDates
        )

        return WakeAlarmScorer().bestAlarmDate(in: window, sleepPatternSummary: summary)
    }

    private func reasonText(for result: WakeAlarmScoreResult) -> String {
        guard let selected = result.candidates.first(where: { $0.date == result.selectedDate }) else {
            return L10n.string("wake.alarm.analysis.reason.unknown")
        }

        if result.candidates.allSatisfy({ $0.nearestPredictedCueDate == nil }) {
            return L10n.string("wake.alarm.analysis.reason.fallback")
        }

        if selected.remProximityScore >= selected.progressScore {
            return L10n.string("wake.alarm.analysis.reason.rem")
        }

        return L10n.string("wake.alarm.analysis.reason.later")
    }

    private func topCandidates(from result: WakeAlarmScoreResult) -> [WakeAlarmCandidate] {
        Array(result.candidates.sorted { lhs, rhs in
            if lhs.score == rhs.score {
                return lhs.date < rhs.date
            }

            return lhs.score > rhs.score
        }.prefix(3))
    }

    private func scoreText(_ score: Double) -> String {
        score.formatted(.number.precision(.fractionLength(2)))
    }

    private func wakeWindow(after sleepStart: Date) -> ClosedRange<Date> {
        let settings = ensureSettings()
        let wakeDay = calendar.date(
            byAdding: .day,
            value: 1,
            to: calendar.startOfDay(for: sleepStart)
        ) ?? sleepStart
        let startDate = wakeDay.addingTimeInterval(TimeInterval(settings.wakeAlarmStartMinutesAfterMidnight * 60))
        var endDate = wakeDay.addingTimeInterval(TimeInterval(settings.wakeAlarmEndMinutesAfterMidnight * 60))

        if endDate < startDate {
            endDate = calendar.date(byAdding: .day, value: 1, to: endDate) ?? endDate
        }

        return startDate...endDate
    }

    private func dateForMinutes(_ minutes: Int) -> Date {
        let today = calendar.startOfDay(for: .now)
        return today.addingTimeInterval(TimeInterval(minutes * 60))
    }

    private func minutesAfterMidnight(from date: Date) -> Int {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

    @discardableResult
    private func ensureSettings() -> AppSettings {
        if let settings {
            return settings
        }

        let settings = AppSettings()
        modelContext.insert(settings)
        return settings
    }
}

#Preview {
    WakeAlarmView(notificationScheduler: PreviewWakeAlarmNotificationScheduler())
        .modelContainer(for: AppSettings.self, inMemory: true)
}

private struct PreviewWakeAlarmNotificationScheduler: NotificationScheduler {
    func requestAuthorization() async throws -> Bool {
        true
    }

    func scheduleRemCueNotifications(
        on cueDates: [Date],
        soundName: RemCueSoundName
    ) async throws -> [RemCueNotificationRequest] {
        RemCueSchedule.notificationRequests(cueDates: cueDates, soundName: soundName)
    }

    func cancelPendingRemCueNotifications() async {}

    func pendingRemCueNotificationCount() async -> Int {
        0
    }

    func scheduleWakeAlarmNotification(on fireDate: Date) async throws -> WakeAlarmNotificationRequest {
        WakeAlarmSchedule.notificationRequest(fireDate: fireDate, now: .distantPast)!
    }

    func cancelPendingWakeAlarmNotifications() async {}
}

private struct WakeAlarmScoreChart: View {
    let result: WakeAlarmScoreResult

    var body: some View {
        GeometryReader { geometry in
            let candidates = result.candidates
            let maxScore = max(candidates.map(\.score).max() ?? 1, 1)
            let barWidth = max(geometry.size.width / CGFloat(max(candidates.count, 1)) - 2, 2)

            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.secondarySystemGroupedBackground))

                HStack(alignment: .bottom, spacing: 2) {
                    ForEach(candidates) { candidate in
                        VStack(spacing: 2) {
                            Spacer(minLength: 0)
                            RoundedRectangle(cornerRadius: 3)
                                .fill(candidate.date == result.selectedDate ? Color.accentColor : Color.blue.opacity(0.55))
                                .frame(
                                    width: barWidth,
                                    height: max(CGFloat(candidate.score / maxScore) * (geometry.size.height - 38), 4)
                                )
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 24)

                VStack {
                    Spacer()
                    HStack {
                        if let first = candidates.first {
                            Text(first.date.formatted(date: .omitted, time: .shortened))
                        }
                        Spacer()
                        if let last = candidates.last {
                            Text(last.date.formatted(date: .omitted, time: .shortened))
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 6)
                }
            }
        }
        .accessibilityLabel(L10n.key("wake.alarm.analysis.chart"))
    }
}

private struct WakeAlarmScoreLegend: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(L10n.key("wake.alarm.analysis.legend.selected"), systemImage: "rectangle.fill")
                .foregroundStyle(.tint)
            Label(L10n.key("wake.alarm.analysis.legend.candidate"), systemImage: "rectangle.fill")
                .foregroundStyle(.blue)
        }
        .font(.caption)
    }
}
