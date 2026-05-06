//
//  SleepAnalysisView.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import SwiftUI

struct SleepAnalysisView: View {
    private let healthKitService: any HealthKitService

    @State private var sampleCount: Int?
    @State private var summary: SleepPatternSummary?
    @State private var samples: [SleepAnalysisSample] = []
    @State private var selectedSleepDayID: Date?
    @State private var statusMessage: String = L10n.string("sleep.analysis.device.note")
    @State private var isLoading = false

    init(healthKitService: any HealthKitService = LiveHealthKitService()) {
        self.healthKitService = healthKitService
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(statusMessage)
                        .foregroundStyle(.secondary)

                    if let sampleCount {
                        LabeledContent(L10n.key("sleep.analysis.sample.count"), value: "\(sampleCount)")
                    } else {
                        LabeledContent(L10n.key("sleep.analysis.sample.count"), value: "-")
                    }
                }

                if let summary {
                    Section(L10n.key("sleep.analysis.summary.section")) {
                        LabeledContent(L10n.key("sleep.analysis.summary.analyzed.nights"), value: "\(summary.analyzedSessionCount)")
                        LabeledContent(L10n.key("sleep.analysis.summary.weekday.nights"), value: "\(summary.weekdaySessionCount)")
                        LabeledContent(L10n.key("sleep.analysis.summary.first.rem"), value: formattedMinutes(summary.finalFirstRemOffsetMinutes))
                        LabeledContent(L10n.key("sleep.analysis.summary.rem.cycle"), value: formattedMinutes(summary.finalRemCycleMinutes))
                        LabeledContent(L10n.key("sleep.analysis.summary.predicted.cues"), value: L10n.string("common.count.items", summary.predictedRemCueDates.count))
                    }
                }

                if !sleepDays.isEmpty {
                    Section(L10n.key("sleep.analysis.daily.section")) {
                        Picker(L10n.key("sleep.analysis.daily.date.picker"), selection: selectedDayBinding) {
                            ForEach(sleepDays) { day in
                                Text(day.displayDate)
                                    .tag(day.id)
                            }
                        }

                        if let selectedDay {
                            SleepStageGraphView(samples: selectedDay.samples)
                                .frame(height: 160)

                            SleepStageLegendView()

                            LabeledContent(
                                L10n.key("sleep.analysis.daily.interval.count"),
                                value: "\(selectedDay.samples.count)"
                            )
                        }
                    }
                }

                Section {
                    Button(L10n.key("sleep.analysis.authorization.button")) {
                        requestAuthorization()
                    }
                    .disabled(isLoading)

                    Button(L10n.key("sleep.analysis.load.button")) {
                        loadRecentSleepSamples()
                    }
                    .disabled(isLoading)
                }
            }
            .navigationTitle(L10n.key("sleep.analysis.title"))
        }
    }

    private func requestAuthorization() {
        Task {
            await runHealthKitAction {
                try await healthKitService.requestSleepAnalysisAuthorization()
                statusMessage = L10n.string("sleep.analysis.authorization.requested")
            }
        }
    }

    private func loadRecentSleepSamples() {
        Task {
            await runHealthKitAction {
                let samples = try await healthKitService.fetchSleepAnalysisSamples(days: 30)
                let intervals = samples.map {
                    SleepStageInterval(
                        startDate: $0.startDate,
                        endDate: $0.endDate,
                        stage: SleepStage(healthKitSleepAnalysisValue: $0.value)
                    )
                }
                let analyzer = SleepPatternAnalyzer()
                let targetSleepStart = Date()
                summary = analyzer.analyze(
                    intervals: intervals,
                    targetSleepStart: targetSleepStart,
                    targetWeekday: Calendar.current.component(.weekday, from: targetSleepStart)
                )
                self.samples = samples
                selectedSleepDayID = sleepDays.first?.id
                sampleCount = samples.count
                statusMessage = L10n.string("sleep.analysis.load.success", samples.count)
            }
        }
    }

    @MainActor
    private func runHealthKitAction(_ action: @escaping () async throws -> Void) async {
        guard healthKitService.isHealthDataAvailable else {
            statusMessage = HealthKitServiceError.unavailable.localizedDescription
            sampleCount = nil
            summary = nil
            samples = []
            selectedSleepDayID = nil
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            try await action()
        } catch {
            statusMessage = localizedHealthKitMessage(for: error)
        }
    }

    private func formattedMinutes(_ value: Double?) -> String {
        guard let value else {
            return "-"
        }

        return L10n.string("sleep.analysis.minutes", Int(value.rounded()))
    }

    private func localizedHealthKitMessage(for error: Error) -> String {
        if let error = error as? LocalizedError,
           let message = error.errorDescription {
            return message
        }

        return L10n.string("healthkit.error.query.failed")
    }

    private var sleepDays: [SleepSampleDay] {
        let calendar = Calendar.current
        let groupedSamples = Dictionary(grouping: samples) { sample in
            calendar.startOfDay(for: sample.startDate)
        }

        return groupedSamples
            .map { day, samples in
                SleepSampleDay(
                    id: day,
                    samples: samples.sorted { $0.startDate < $1.startDate }
                )
            }
            .sorted { $0.id > $1.id }
    }

    private var selectedDay: SleepSampleDay? {
        guard let selectedSleepDayID else {
            return sleepDays.first
        }

        return sleepDays.first { $0.id == selectedSleepDayID } ?? sleepDays.first
    }

    private var selectedDayBinding: Binding<Date> {
        Binding(
            get: { selectedDay?.id ?? sleepDays.first?.id ?? .now },
            set: { selectedSleepDayID = $0 }
        )
    }
}

#Preview {
    SleepAnalysisView(healthKitService: PreviewHealthKitService())
}

private struct SleepSampleDay: Identifiable {
    let id: Date
    let samples: [SleepAnalysisSample]

    var displayDate: String {
        id.formatted(date: .abbreviated, time: .omitted)
    }
}

private struct SleepStageGraphView: View {
    let samples: [SleepAnalysisSample]

    var body: some View {
        GeometryReader { geometry in
            let graphSamples = samples.filter { $0.endDate > $0.startDate }
            let startDate = graphSamples.map(\.startDate).min()
            let endDate = graphSamples.map(\.endDate).max()

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.secondarySystemGroupedBackground))

                if let startDate, let endDate, endDate > startDate {
                    ForEach(graphSamples) { sample in
                        SleepStageBar(
                            sample: sample,
                            startDate: startDate,
                            endDate: endDate,
                            size: geometry.size
                        )
                    }

                    VStack {
                        Spacer()
                        HStack {
                            Text(startDate.formatted(date: .omitted, time: .shortened))
                            Spacer()
                            Text(endDate.formatted(date: .omitted, time: .shortened))
                        }
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.bottom, 6)
                    }
                } else {
                    ContentUnavailableView(L10n.key("sleep.analysis.daily.empty"), systemImage: "chart.bar")
                }
            }
        }
        .accessibilityLabel(L10n.key("sleep.analysis.daily.graph"))
    }
}

private struct SleepStageBar: View {
    let sample: SleepAnalysisSample
    let startDate: Date
    let endDate: Date
    let size: CGSize

    var body: some View {
        let totalDuration = max(endDate.timeIntervalSince(startDate), 1)
        let x = CGFloat(sample.startDate.timeIntervalSince(startDate) / totalDuration) * size.width
        let width = max(CGFloat(sample.endDate.timeIntervalSince(sample.startDate) / totalDuration) * size.width, 2)
        let stage = SleepStage(healthKitSleepAnalysisValue: sample.value)
        let band = bandLayout(for: stage, height: size.height)

        RoundedRectangle(cornerRadius: 4)
            .fill(color(for: stage))
            .frame(width: width, height: band.height)
            .offset(x: x, y: band.y)
    }

    private func bandLayout(for stage: SleepStage, height: CGFloat) -> (y: CGFloat, height: CGFloat) {
        let availableHeight = max(height - 28, 80)

        switch stage {
        case .awake:
            return (12, availableHeight * 0.22)
        case .rem:
            return (availableHeight * 0.28, availableHeight * 0.25)
        case .asleep:
            return (availableHeight * 0.58, availableHeight * 0.34)
        case .other:
            return (availableHeight * 0.46, availableHeight * 0.18)
        }
    }

    private func color(for stage: SleepStage) -> Color {
        switch stage {
        case .awake:
            return .orange
        case .rem:
            return .purple
        case .asleep:
            return .blue
        case .other:
            return .gray
        }
    }
}

private struct SleepStageLegendView: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 8)], alignment: .leading, spacing: 8) {
            LegendItem(color: .orange, title: L10n.string("sleep.stage.awake"))
            LegendItem(color: .purple, title: L10n.string("sleep.stage.rem"))
            LegendItem(color: .blue, title: L10n.string("sleep.stage.asleep"))
            LegendItem(color: .gray, title: L10n.string("sleep.stage.other"))
        }
    }
}

private struct LegendItem: View {
    let color: Color
    let title: String

    var body: some View {
        Label {
            Text(title)
                .font(.caption)
        } icon: {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
        }
    }
}

private struct PreviewHealthKitService: HealthKitService {
    let isHealthDataAvailable = true

    func requestSleepAnalysisAuthorization() async throws {}

    func fetchSleepAnalysisSamples(days: Int) async throws -> [SleepAnalysisSample] {
        [
            SleepAnalysisSample(
                startDate: .now.addingTimeInterval(-8 * 60 * 60),
                endDate: .now,
                value: 0
            )
        ]
    }
}
