//
//  NotificationSchedulerTests.swift
//  LUMENTests
//
//  Created by Codex on 5/4/26.
//

import Foundation
import Testing
@testable import LUMEN

struct NotificationSchedulerTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    @Test func notificationSchedulerProtocolCanBeMocked() async throws {
        let scheduler = MockNotificationScheduler()
        let targetSleepStart = date(year: 2026, month: 5, day: 4, hour: 23)
        let cueDates = RemCueSchedule.predictedCueDates(targetSleepStart: targetSleepStart)
        let wakeDate = targetSleepStart.addingTimeInterval(8 * 60 * 60)

        let isGranted = try await scheduler.requestAuthorization()
        let requests = try await scheduler.scheduleRemCueNotifications(
            on: cueDates,
            soundName: .beepSoft
        )
        let wakeRequest = try await scheduler.scheduleWakeAlarmNotification(on: wakeDate)
        let pendingRemCueCount = await scheduler.pendingRemCueNotificationCount()
        await scheduler.cancelPendingRemCueNotifications()
        await scheduler.cancelPendingWakeAlarmNotifications()

        #expect(isGranted)
        #expect(requests.count == 3)
        #expect(pendingRemCueCount == 3)
        #expect(requests.allSatisfy { $0.soundName == .beepSoft })
        #expect(wakeRequest.fireDate == wakeDate)
        #expect(scheduler.didCancelRemCue)
        #expect(scheduler.didCancelWakeAlarm)
    }

    @Test func predictedCueDatesUseTargetSleepStartOffsetAndMaxThree() {
        let targetSleepStart = date(year: 2026, month: 5, day: 4, hour: 23)

        let cueDates = RemCueSchedule.predictedCueDates(
            targetSleepStart: targetSleepStart,
            firstRemOffsetMinutes: 90,
            remCycleMinutes: 85,
            cueOffsetMinutes: 5,
            maxCueCount: 3
        )

        #expect(cueDates == [
            targetSleepStart.addingTimeInterval(95 * 60),
            targetSleepStart.addingTimeInterval(180 * 60),
            targetSleepStart.addingTimeInterval(265 * 60)
        ])
    }

    @Test func nextTargetSleepStartUsesTodayWhenStillUpcoming() {
        let now = date(year: 2026, month: 5, day: 4, hour: 21)
        let expected = date(year: 2026, month: 5, day: 4, hour: 23)

        let sleepStart = RemCueSchedule.nextTargetSleepStart(
            now: now,
            calendar: calendar,
            hour: 23
        )

        #expect(sleepStart == expected)
    }

    @Test func nextTargetSleepStartMovesToTomorrowWhenTimeAlreadyPassed() {
        let now = date(year: 2026, month: 5, day: 4, hour: 23).addingTimeInterval(60)
        let expected = date(year: 2026, month: 5, day: 5, hour: 23)

        let sleepStart = RemCueSchedule.nextTargetSleepStart(
            now: now,
            calendar: calendar,
            hour: 23
        )

        #expect(sleepStart == expected)
    }

    @Test func notificationRequestsFilterPastDatesAndSortFutureDates() {
        let now = date(year: 2026, month: 5, day: 4, hour: 12)
        let past = now.addingTimeInterval(-60)
        let later = now.addingTimeInterval(120)
        let sooner = now.addingTimeInterval(60)

        let requests = RemCueSchedule.notificationRequests(
            cueDates: [past, later, sooner],
            soundName: .xylophoneSoft,
            now: now
        )

        #expect(requests.map(\.fireDate) == [sooner, later])
        #expect(requests.allSatisfy { $0.id.hasPrefix(RemCueNotificationRequest.identifierPrefix) })
        #expect(requests.allSatisfy { $0.soundName == .xylophoneSoft })
    }

    @Test func wakeAlarmNotificationRequestSkipsPastDate() {
        let now = date(year: 2026, month: 5, day: 4, hour: 12)

        let pastRequest = WakeAlarmSchedule.notificationRequest(
            fireDate: now.addingTimeInterval(-60),
            now: now
        )
        let futureRequest = WakeAlarmSchedule.notificationRequest(
            fireDate: now.addingTimeInterval(60),
            now: now
        )

        #expect(pastRequest == nil)
        #expect(futureRequest?.id.hasPrefix(WakeAlarmNotificationRequest.identifierPrefix) == true)
    }

    private func date(year: Int, month: Int, day: Int, hour: Int) -> Date {
        DateComponents(
            calendar: calendar,
            timeZone: calendar.timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour
        ).date!
    }
}

private final class MockNotificationScheduler: NotificationScheduler {
    private(set) var didCancelRemCue = false
    private(set) var didCancelWakeAlarm = false
    private var pendingRemCueCount = 0

    func requestAuthorization() async throws -> Bool {
        true
    }

    func scheduleRemCueNotifications(
        on cueDates: [Date],
        soundName: RemCueSoundName
    ) async throws -> [RemCueNotificationRequest] {
        let requests = RemCueSchedule.notificationRequests(
            cueDates: cueDates,
            soundName: soundName,
            now: .distantPast
        )
        pendingRemCueCount = requests.count
        return requests
    }

    func pendingRemCueNotificationCount() async -> Int {
        pendingRemCueCount
    }

    func cancelPendingRemCueNotifications() async {
        didCancelRemCue = true
        pendingRemCueCount = 0
    }

    func scheduleWakeAlarmNotification(on fireDate: Date) async throws -> WakeAlarmNotificationRequest {
        WakeAlarmSchedule.notificationRequest(fireDate: fireDate, now: .distantPast)!
    }

    func cancelPendingWakeAlarmNotifications() async {
        didCancelWakeAlarm = true
    }
}
