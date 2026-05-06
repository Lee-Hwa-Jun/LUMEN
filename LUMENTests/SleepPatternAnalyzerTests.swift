//
//  SleepPatternAnalyzerTests.swift
//  LUMENTests
//
//  Created by Codex on 5/4/26.
//

import Foundation
import Testing
@testable import LUMEN

struct SleepPatternAnalyzerTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    @Test func analyzesGlobalOffsetsCyclesAndCueDates() {
        let analyzer = SleepPatternAnalyzer(calendar: calendar)
        let monday = date(year: 2026, month: 5, day: 4, hour: 23)
        let tuesday = date(year: 2026, month: 5, day: 5, hour: 23)
        let target = date(year: 2026, month: 5, day: 6, hour: 23)

        let summary = analyzer.analyze(
            intervals: session(start: monday, remOffsets: [90, 180, 270])
                + session(start: tuesday, remOffsets: [100, 200, 300]),
            targetSleepStart: target,
            targetWeekday: 4
        )

        #expect(summary.analyzedSessionCount == 2)
        #expect(summary.globalFirstRemOffsetMinutes == 95)
        #expect(summary.globalRemCycleMinutes == 95)
        #expect(summary.finalFirstRemOffsetMinutes == 95)
        #expect(summary.finalRemCycleMinutes == 95)
        #expect(summary.predictedRemCueDates == [
            target.addingTimeInterval(100 * 60),
            target.addingTimeInterval(195 * 60),
            target.addingTimeInterval(290 * 60)
        ])
    }

    @Test func appliesWeekdayWeightingWhenAtLeastThreeSessionsExist() {
        let analyzer = SleepPatternAnalyzer(calendar: calendar)
        let target = date(year: 2026, month: 6, day: 1, hour: 23)
        let targetWeekday = calendar.component(.weekday, from: target)

        let intervals = session(start: date(year: 2026, month: 5, day: 4, hour: 23), remOffsets: [80, 170])
            + session(start: date(year: 2026, month: 5, day: 11, hour: 23), remOffsets: [100, 190])
            + session(start: date(year: 2026, month: 5, day: 18, hour: 23), remOffsets: [120, 210])
            + session(start: date(year: 2026, month: 5, day: 6, hour: 23), remOffsets: [200, 320])

        let summary = analyzer.analyze(
            intervals: intervals,
            targetSleepStart: target,
            targetWeekday: targetWeekday
        )

        #expect(summary.weekdaySessionCount == 3)
        #expect(summary.weekdayFirstRemOffsetMinutes == 100)
        #expect(summary.weekdayRemCycleMinutes == 90)
        #expect(summary.globalFirstRemOffsetMinutes == 125)
        #expect(summary.globalRemCycleMinutes == 97.5)
        #expect(summary.finalFirstRemOffsetMinutes == 108.75)
        #expect(summary.finalRemCycleMinutes == 92.625)
    }

    @Test func usesGlobalValuesWhenSameWeekdayDataIsInsufficient() {
        let analyzer = SleepPatternAnalyzer(calendar: calendar)
        let target = date(year: 2026, month: 6, day: 1, hour: 23)
        let targetWeekday = calendar.component(.weekday, from: target)

        let intervals = session(start: date(year: 2026, month: 5, day: 4, hour: 23), remOffsets: [80, 170])
            + session(start: date(year: 2026, month: 5, day: 11, hour: 23), remOffsets: [100, 190])
            + session(start: date(year: 2026, month: 5, day: 6, hour: 23), remOffsets: [200, 320])

        let summary = analyzer.analyze(
            intervals: intervals,
            targetSleepStart: target,
            targetWeekday: targetWeekday
        )

        #expect(summary.weekdaySessionCount == 2)
        #expect(summary.globalFirstRemOffsetMinutes == summary.finalFirstRemOffsetMinutes)
        #expect(summary.globalRemCycleMinutes == summary.finalRemCycleMinutes)
    }

    @Test func returnsEmptySummaryWhenNoRemExists() {
        let analyzer = SleepPatternAnalyzer(calendar: calendar)
        let target = date(year: 2026, month: 5, day: 7, hour: 23)
        let start = date(year: 2026, month: 5, day: 4, hour: 23)

        let summary = analyzer.analyze(
            intervals: [
                SleepStageInterval(
                    startDate: start,
                    endDate: start.addingTimeInterval(8 * 60 * 60),
                    stage: .asleep
                )
            ],
            targetSleepStart: target,
            targetWeekday: calendar.component(.weekday, from: target)
        )

        #expect(summary.analyzedSessionCount == 0)
        #expect(summary.globalFirstRemOffsetMinutes == nil)
        #expect(summary.predictedRemCueDates.isEmpty)
    }

    @Test func oneRemSessionHasNoCycleButStillPredictsOneCue() {
        let analyzer = SleepPatternAnalyzer(calendar: calendar)
        let target = date(year: 2026, month: 5, day: 7, hour: 23)

        let summary = analyzer.analyze(
            intervals: session(
                start: date(year: 2026, month: 5, day: 4, hour: 23),
                remOffsets: [90]
            ),
            targetSleepStart: target,
            targetWeekday: calendar.component(.weekday, from: target)
        )

        #expect(summary.analyzedSessionCount == 1)
        #expect(summary.globalFirstRemOffsetMinutes == 90)
        #expect(summary.globalRemCycleMinutes == nil)
        #expect(summary.predictedRemCueDates == [
            target.addingTimeInterval(95 * 60)
        ])
    }

    @Test func ignoresSessionsWithoutAsleepStart() {
        let analyzer = SleepPatternAnalyzer(calendar: calendar)
        let target = date(year: 2026, month: 5, day: 7, hour: 23)
        let remStart = date(year: 2026, month: 5, day: 4, hour: 23)

        let summary = analyzer.analyze(
            intervals: [
                SleepStageInterval(
                    startDate: remStart,
                    endDate: remStart.addingTimeInterval(20 * 60),
                    stage: .rem
                )
            ],
            targetSleepStart: target,
            targetWeekday: calendar.component(.weekday, from: target)
        )

        #expect(summary.analyzedSessionCount == 0)
        #expect(summary.predictedRemCueDates.isEmpty)
    }

    private func session(start: Date, remOffsets: [Double]) -> [SleepStageInterval] {
        var intervals = [
            SleepStageInterval(
                startDate: start,
                endDate: start.addingTimeInterval(8 * 60 * 60),
                stage: .asleep
            )
        ]

        intervals += remOffsets.map { offset in
            SleepStageInterval(
                startDate: start.addingTimeInterval(offset * 60),
                endDate: start.addingTimeInterval((offset + 20) * 60),
                stage: .rem
            )
        }

        return intervals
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
