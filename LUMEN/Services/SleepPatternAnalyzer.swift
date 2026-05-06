//
//  SleepPatternAnalyzer.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation

enum SleepStage: Equatable {
    case asleep
    case rem
    case awake
    case other

    init(healthKitSleepAnalysisValue value: Int) {
        switch value {
        case 1, 3, 4:
            self = .asleep
        case 5:
            self = .rem
        case 2:
            self = .awake
        default:
            self = .other
        }
    }
}

struct SleepStageInterval: Identifiable, Equatable {
    let id: UUID
    let startDate: Date
    let endDate: Date
    let stage: SleepStage

    init(
        id: UUID = UUID(),
        startDate: Date,
        endDate: Date,
        stage: SleepStage
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.stage = stage
    }
}

struct SleepPatternSummary: Equatable {
    let analyzedSessionCount: Int
    let globalFirstRemOffsetMinutes: Double?
    let globalRemCycleMinutes: Double?
    let weekdayFirstRemOffsetMinutes: Double?
    let weekdayRemCycleMinutes: Double?
    let weekdaySessionCount: Int
    let finalFirstRemOffsetMinutes: Double?
    let finalRemCycleMinutes: Double?
    let predictedRemCueDates: [Date]
}

struct SleepPatternAnalyzer {
    private let calendar: Calendar
    private let sessionBreakInterval: TimeInterval
    private let cueAdjustmentMinutes: Double
    private let maxCueCount: Int

    init(
        calendar: Calendar = .current,
        sessionBreakHours: Double = 6,
        cueAdjustmentMinutes: Double = 5,
        maxCueCount: Int = 3
    ) {
        self.calendar = calendar
        self.sessionBreakInterval = sessionBreakHours * 60 * 60
        self.cueAdjustmentMinutes = cueAdjustmentMinutes
        self.maxCueCount = maxCueCount
    }

    func analyze(
        intervals: [SleepStageInterval],
        targetSleepStart: Date,
        targetWeekday: Int
    ) -> SleepPatternSummary {
        let sessions = makeNightlySessions(from: intervals)
            .compactMap(makeAnalyzedSession)

        let firstRemOffsets = sessions.map(\.firstRemOffsetMinutes)
        let globalFirstRemOffset = average(firstRemOffsets)
        let globalCycle = average(sessions.flatMap(\.remCycleMinutes))

        let weekdaySessions = sessions.filter { session in
            calendar.component(.weekday, from: session.sleepStart) == targetWeekday
        }
        let weekdayFirstRemOffset = average(weekdaySessions.map(\.firstRemOffsetMinutes))
        let weekdayCycle = average(weekdaySessions.flatMap(\.remCycleMinutes))

        let useWeekdayWeighting = weekdaySessions.count >= 3
        let finalFirstRemOffset = weightedValue(
            weekday: weekdayFirstRemOffset,
            global: globalFirstRemOffset,
            useWeekdayWeighting: useWeekdayWeighting
        )
        let finalCycle = weightedValue(
            weekday: weekdayCycle,
            global: globalCycle,
            useWeekdayWeighting: useWeekdayWeighting
        )

        return SleepPatternSummary(
            analyzedSessionCount: sessions.count,
            globalFirstRemOffsetMinutes: globalFirstRemOffset,
            globalRemCycleMinutes: globalCycle,
            weekdayFirstRemOffsetMinutes: weekdayFirstRemOffset,
            weekdayRemCycleMinutes: weekdayCycle,
            weekdaySessionCount: weekdaySessions.count,
            finalFirstRemOffsetMinutes: finalFirstRemOffset,
            finalRemCycleMinutes: finalCycle,
            predictedRemCueDates: predictedCueDates(
                targetSleepStart: targetSleepStart,
                firstRemOffsetMinutes: finalFirstRemOffset,
                cycleMinutes: finalCycle
            )
        )
    }

    private func makeNightlySessions(from intervals: [SleepStageInterval]) -> [[SleepStageInterval]] {
        let sortedIntervals = intervals
            .filter { $0.endDate > $0.startDate }
            .filter { $0.stage == .asleep || $0.stage == .rem }
            .sorted { $0.startDate < $1.startDate }

        return sortedIntervals.reduce(into: [[SleepStageInterval]]()) { sessions, interval in
            guard let lastInterval = sessions.last?.last else {
                sessions.append([interval])
                return
            }

            if interval.startDate.timeIntervalSince(lastInterval.endDate) > sessionBreakInterval {
                sessions.append([interval])
            } else {
                sessions[sessions.count - 1].append(interval)
            }
        }
    }

    private func makeAnalyzedSession(from intervals: [SleepStageInterval]) -> AnalyzedSleepSession? {
        guard let sleepStart = intervals
            .filter({ $0.stage == .asleep })
            .map(\.startDate)
            .min()
        else {
            return nil
        }

        let remOffsets = intervals
            .filter { $0.stage == .rem && $0.startDate >= sleepStart }
            .map { $0.startDate.timeIntervalSince(sleepStart) / 60 }
            .sorted()

        guard let firstRemOffset = remOffsets.first else {
            return nil
        }

        let cycles = zip(remOffsets, remOffsets.dropFirst()).map { previous, next in
            next - previous
        }

        return AnalyzedSleepSession(
            sleepStart: sleepStart,
            firstRemOffsetMinutes: firstRemOffset,
            remCycleMinutes: cycles
        )
    }

    private func weightedValue(
        weekday: Double?,
        global: Double?,
        useWeekdayWeighting: Bool
    ) -> Double? {
        guard useWeekdayWeighting else {
            return global
        }

        switch (weekday, global) {
        case let (.some(weekday), .some(global)):
            return weekday * 0.65 + global * 0.35
        case let (.some(weekday), .none):
            return weekday
        case let (.none, .some(global)):
            return global
        case (.none, .none):
            return nil
        }
    }

    private func predictedCueDates(
        targetSleepStart: Date,
        firstRemOffsetMinutes: Double?,
        cycleMinutes: Double?
    ) -> [Date] {
        guard let firstRemOffsetMinutes else {
            return []
        }

        var cueDates = [
            targetSleepStart.addingTimeInterval((firstRemOffsetMinutes + cueAdjustmentMinutes) * 60)
        ]

        if let cycleMinutes, cycleMinutes > 0 {
            while cueDates.count < maxCueCount {
                let nextCueDate = targetSleepStart.addingTimeInterval(
                    (firstRemOffsetMinutes + Double(cueDates.count) * cycleMinutes + cueAdjustmentMinutes) * 60
                )
                cueDates.append(nextCueDate)
            }
        }

        return Array(cueDates.prefix(maxCueCount))
    }

    private func average(_ values: [Double]) -> Double? {
        guard !values.isEmpty else {
            return nil
        }

        return values.reduce(0, +) / Double(values.count)
    }
}

private struct AnalyzedSleepSession {
    let sleepStart: Date
    let firstRemOffsetMinutes: Double
    let remCycleMinutes: [Double]
}
