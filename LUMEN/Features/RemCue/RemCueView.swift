//
//  RemCueView.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import SwiftData
import SwiftUI

struct RemCueView: View {
    private let notificationScheduler: any NotificationScheduler

    @Environment(\.modelContext) private var modelContext
    @Query private var settingsRows: [AppSettings]
    @State private var statusMessage = L10n.string("remcue.prediction.note")
    @State private var scheduledCount = 0
    @State private var isLoading = false

    init(notificationScheduler: any NotificationScheduler = LiveNotificationScheduler()) {
        self.notificationScheduler = notificationScheduler
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(statusMessage)
                        .foregroundStyle(.secondary)
                }

                Section(L10n.key("remcue.predicted.times.section")) {
                    ForEach(predictedCueDates, id: \.self) { date in
                        LabeledContent(L10n.key("remcue.cue.label"), value: date.formatted(date: .abbreviated, time: .shortened))
                    }
                }

                Section {
                    Button(L10n.key("remcue.authorization.button")) {
                        requestAuthorization()
                    }
                    .disabled(isLoading)

                    Button(L10n.key("remcue.schedule.button")) {
                        scheduleNotifications()
                    }
                    .disabled(isLoading || predictedCueDates.isEmpty)

                    Button(L10n.key("remcue.cancel.button"), role: .destructive) {
                        cancelNotifications()
                    }
                    .disabled(isLoading)

                    if scheduledCount > 0 {
                        LabeledContent(L10n.key("remcue.scheduled.count"), value: L10n.string("common.count.items", scheduledCount))
                    }
                }
            }
            .navigationTitle(L10n.key("remcue.title"))
            .task {
                ensureSettings()
                scheduledCount = await notificationScheduler.pendingRemCueNotificationCount()
            }
        }
    }

    private var selectedSoundName: RemCueSoundName {
        RemCueSoundName(settingsValue: settingsRows.first?.selectedRemCueSoundName ?? RemCueSoundName.defaultSound.rawValue)
    }

    private var cueOffsetMinutes: Int {
        settingsRows.first?.remCueOffsetMinutes ?? 5
    }

    private var predictedCueDates: [Date] {
        let targetSleepStart = RemCueSchedule.nextTargetSleepStart()
        return RemCueSchedule.predictedCueDates(
            targetSleepStart: targetSleepStart,
            cueOffsetMinutes: cueOffsetMinutes
        )
    }

    private func requestAuthorization() {
        Task {
            await runNotificationAction {
                let isGranted = try await notificationScheduler.requestAuthorization()
                statusMessage = isGranted
                    ? L10n.string("remcue.authorization.granted")
                    : L10n.string("remcue.authorization.denied")
            }
        }
    }

    private func scheduleNotifications() {
        Task {
            await runNotificationAction {
                let requests = try await notificationScheduler.scheduleRemCueNotifications(
                    on: predictedCueDates,
                    soundName: selectedSoundName
                )
                scheduledCount = requests.count
                statusMessage = L10n.string("remcue.schedule.success", requests.count)
            }
        }
    }

    private func cancelNotifications() {
        Task {
            await runNotificationAction {
                await notificationScheduler.cancelPendingRemCueNotifications()
                scheduledCount = 0
                statusMessage = L10n.string("remcue.cancel.success")
            }
        }
    }

    @MainActor
    private func runNotificationAction(_ action: @escaping () async throws -> Void) async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await action()
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func ensureSettings() {
        guard settingsRows.isEmpty else {
            return
        }

        modelContext.insert(AppSettings())
    }
}

#Preview {
    RemCueView(notificationScheduler: PreviewNotificationScheduler())
        .modelContainer(for: AppSettings.self, inMemory: true)
}

private struct PreviewNotificationScheduler: NotificationScheduler {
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
