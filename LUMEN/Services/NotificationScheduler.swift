//
//  NotificationScheduler.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation

nonisolated enum RemCueSoundName: String, CaseIterable, Identifiable {
    case defaultSound = "default"
    case xylophoneSoft = "cue_xylophone_soft.caf"
    case xylophoneBright = "cue_xylophone_bright.caf"
    case beepSoft = "cue_beep_soft.caf"
    case beepLow = "cue_beep_low.caf"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .defaultSound:
            L10n.string("settings.remcue.sound.default")
        case .xylophoneSoft:
            L10n.string("settings.remcue.sound.xylophone.soft")
        case .xylophoneBright:
            L10n.string("settings.remcue.sound.xylophone.bright")
        case .beepSoft:
            L10n.string("settings.remcue.sound.beep.soft")
        case .beepLow:
            L10n.string("settings.remcue.sound.beep.low")
        }
    }

    init(settingsValue: String) {
        self = Self(rawValue: settingsValue) ?? .defaultSound
    }
}

nonisolated struct RemCueNotificationRequest: Identifiable, Equatable {
    static let identifierPrefix = "rem-cue-"

    let id: String
    let fireDate: Date
    let soundName: RemCueSoundName

    init(id: String, fireDate: Date, soundName: RemCueSoundName) {
        self.id = id
        self.fireDate = fireDate
        self.soundName = soundName
    }
}

nonisolated struct WakeAlarmNotificationRequest: Identifiable, Equatable {
    static let identifierPrefix = "wake-alarm-"

    let id: String
    let fireDate: Date

    init(id: String, fireDate: Date) {
        self.id = id
        self.fireDate = fireDate
    }
}

nonisolated protocol NotificationScheduler {
    func requestAuthorization() async throws -> Bool
    func scheduleRemCueNotifications(
        on cueDates: [Date],
        soundName: RemCueSoundName
    ) async throws -> [RemCueNotificationRequest]
    func pendingRemCueNotificationCount() async -> Int
    func cancelPendingRemCueNotifications() async
    func scheduleWakeAlarmNotification(on fireDate: Date) async throws -> WakeAlarmNotificationRequest
    func cancelPendingWakeAlarmNotifications() async
}

nonisolated enum RemCueSchedule {
    static func nextTargetSleepStart(
        now: Date = .now,
        calendar: Calendar = .current,
        hour: Int = 23,
        minute: Int = 0
    ) -> Date {
        let startOfDay = calendar.startOfDay(for: now)
        let todayTarget = calendar.date(
            bySettingHour: hour,
            minute: minute,
            second: 0,
            of: startOfDay
        ) ?? now

        if todayTarget > now {
            return todayTarget
        }

        return calendar.date(byAdding: .day, value: 1, to: todayTarget) ?? todayTarget
    }

    static func predictedCueDates(
        targetSleepStart: Date,
        firstRemOffsetMinutes: Int = 90,
        remCycleMinutes: Int = 90,
        cueOffsetMinutes: Int = 5,
        maxCueCount: Int = 3
    ) -> [Date] {
        guard maxCueCount > 0 else {
            return []
        }

        return (0..<maxCueCount).map { index in
            let minutes = firstRemOffsetMinutes + index * remCycleMinutes + cueOffsetMinutes
            return targetSleepStart.addingTimeInterval(TimeInterval(minutes * 60))
        }
    }

    static func notificationRequests(
        cueDates: [Date],
        soundName: RemCueSoundName,
        now: Date = .now
    ) -> [RemCueNotificationRequest] {
        cueDates
            .filter { $0 > now }
            .sorted()
            .enumerated()
            .map { index, date in
                RemCueNotificationRequest(
                    id: "\(RemCueNotificationRequest.identifierPrefix)\(index)-\(Int(date.timeIntervalSince1970))",
                    fireDate: date,
                    soundName: soundName
                )
            }
    }
}

nonisolated enum WakeAlarmSchedule {
    static func notificationRequest(
        fireDate: Date,
        now: Date = .now
    ) -> WakeAlarmNotificationRequest? {
        guard fireDate > now else {
            return nil
        }

        return WakeAlarmNotificationRequest(
            id: "\(WakeAlarmNotificationRequest.identifierPrefix)\(Int(fireDate.timeIntervalSince1970))",
            fireDate: fireDate
        )
    }
}
