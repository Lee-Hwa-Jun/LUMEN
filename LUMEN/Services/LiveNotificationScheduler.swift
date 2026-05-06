//
//  LiveNotificationScheduler.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation
import UserNotifications

nonisolated final class LiveNotificationScheduler: NotificationScheduler {
    private let center: UNUserNotificationCenter
    private let calendar: Calendar
    private let bundle: Bundle

    init(
        center: UNUserNotificationCenter = .current(),
        calendar: Calendar = .current,
        bundle: Bundle = .main
    ) {
        self.center = center
        self.calendar = calendar
        self.bundle = bundle
    }

    func requestAuthorization() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound])
    }

    func scheduleRemCueNotifications(
        on cueDates: [Date],
        soundName: RemCueSoundName
    ) async throws -> [RemCueNotificationRequest] {
        try await validateNotificationAuthorization()
        await cancelPendingRemCueNotifications()

        let requests = RemCueSchedule.notificationRequests(
            cueDates: cueDates,
            soundName: soundName
        )

        for request in requests {
            try await center.add(notificationRequest(for: request))
        }

        return requests
    }

    func cancelPendingRemCueNotifications() async {
        let pendingRequests = await center.pendingNotificationRequests()
        let remCueIdentifiers = pendingRequests
            .map(\.identifier)
            .filter { $0.hasPrefix(RemCueNotificationRequest.identifierPrefix) }

        center.removePendingNotificationRequests(withIdentifiers: remCueIdentifiers)
    }

    func pendingRemCueNotificationCount() async -> Int {
        let pendingRequests = await center.pendingNotificationRequests()
        return pendingRequests
            .map(\.identifier)
            .filter { $0.hasPrefix(RemCueNotificationRequest.identifierPrefix) }
            .count
    }

    func scheduleWakeAlarmNotification(on fireDate: Date) async throws -> WakeAlarmNotificationRequest {
        try await validateNotificationAuthorization()
        await cancelPendingWakeAlarmNotifications()

        guard let request = WakeAlarmSchedule.notificationRequest(fireDate: fireDate) else {
            throw NotificationSchedulerError.pastDate
        }

        try await center.add(notificationRequest(for: request))
        return request
    }

    func cancelPendingWakeAlarmNotifications() async {
        let pendingRequests = await center.pendingNotificationRequests()
        let wakeAlarmIdentifiers = pendingRequests
            .map(\.identifier)
            .filter { $0.hasPrefix(WakeAlarmNotificationRequest.identifierPrefix) }

        center.removePendingNotificationRequests(withIdentifiers: wakeAlarmIdentifiers)
    }

    private func validateNotificationAuthorization() async throws {
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return
        case .notDetermined:
            throw NotificationSchedulerError.authorizationNotDetermined
        case .denied:
            throw NotificationSchedulerError.authorizationDenied
        @unknown default:
            throw NotificationSchedulerError.authorizationDenied
        }
    }

    private func notificationRequest(
        for request: RemCueNotificationRequest
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = L10n.string("notification.remcue.title")
        content.body = L10n.string("notification.remcue.body")
        content.sound = request.soundName.notificationSound(bundle: bundle)

        let components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: request.fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        return UNNotificationRequest(
            identifier: request.id,
            content: content,
            trigger: trigger
        )
    }

    private func notificationRequest(
        for request: WakeAlarmNotificationRequest
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = L10n.string("notification.wake.title")
        content.body = L10n.string("notification.wake.body")
        content.sound = .default

        let components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: request.fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        return UNNotificationRequest(
            identifier: request.id,
            content: content,
            trigger: trigger
        )
    }
}

enum NotificationSchedulerError: LocalizedError {
    case authorizationNotDetermined
    case authorizationDenied
    case pastDate

    var errorDescription: String? {
        switch self {
        case .authorizationNotDetermined:
            L10n.string("notification.error.authorization.not.determined")
        case .authorizationDenied:
            L10n.string("notification.error.authorization.denied")
        case .pastDate:
            L10n.string("notification.error.past.date")
        }
    }
}

private extension UNUserNotificationCenter {
    func pendingNotificationRequests() async -> [UNNotificationRequest] {
        await withCheckedContinuation { continuation in
            getPendingNotificationRequests { requests in
                continuation.resume(returning: requests)
            }
        }
    }

    func add(_ request: UNNotificationRequest) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            add(request) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }
}

nonisolated private extension RemCueSoundName {
    func notificationSound(bundle: Bundle) -> UNNotificationSound {
        guard self != .defaultSound else {
            return .default
        }

        let fileName = (rawValue as NSString).deletingPathExtension
        let fileExtension = (rawValue as NSString).pathExtension
        guard bundle.url(forResource: fileName, withExtension: fileExtension) != nil else {
            return .default
        }

        return UNNotificationSound(named: UNNotificationSoundName(rawValue))
    }
}
