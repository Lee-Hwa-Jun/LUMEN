//
//  WakeAlarmScorerTests.swift
//  LUMENTests
//
//  Created by Codex on 5/4/26.
//

import Foundation
import Testing
@testable import LUMEN

struct WakeAlarmScorerTests {
    @Test func selectsCandidateNearPredictedRemCueInsideWindow() throws {
        let scorer = WakeAlarmScorer(candidateStepMinutes: 5)
        let lowerBound = Date(timeIntervalSince1970: 1_775_113_800)
        let cueDate = lowerBound.addingTimeInterval(20 * 60)
        let upperBound = lowerBound.addingTimeInterval(60 * 60)

        let result = try #require(
            scorer.bestAlarmDate(
                in: lowerBound...upperBound,
                sleepPatternSummary: summary(predictedCueDates: [cueDate])
            )
        )

        #expect(result.selectedDate == cueDate)
        #expect(result.candidates.count == 13)
        #expect(result.candidates.first(where: { $0.date == cueDate })?.remProximityScore == 1)
    }

    @Test func fallsBackToEndOfWindowWhenNoPredictionExists() throws {
        let scorer = WakeAlarmScorer(candidateStepMinutes: 10)
        let lowerBound = Date(timeIntervalSince1970: 1_775_113_800)
        let upperBound = lowerBound.addingTimeInterval(30 * 60)

        let result = try #require(
            scorer.bestAlarmDate(
                in: lowerBound...upperBound,
                sleepPatternSummary: summary(predictedCueDates: [])
            )
        )

        #expect(result.selectedDate == upperBound)
        #expect(result.candidates.last?.progressScore == 1)
        #expect(result.candidates.last?.remProximityScore == 0)
    }

    @Test func includesUpperBoundWhenWindowDoesNotAlignToStep() throws {
        let scorer = WakeAlarmScorer(candidateStepMinutes: 20)
        let lowerBound = Date(timeIntervalSince1970: 1_775_113_800)
        let upperBound = lowerBound.addingTimeInterval(50 * 60)

        let result = try #require(
            scorer.bestAlarmDate(
                in: lowerBound...upperBound,
                sleepPatternSummary: summary(predictedCueDates: [])
            )
        )

        #expect(result.candidates.map(\.date).contains(upperBound))
        #expect(result.selectedDate == upperBound)
    }

    private func summary(predictedCueDates: [Date]) -> SleepPatternSummary {
        SleepPatternSummary(
            analyzedSessionCount: 4,
            globalFirstRemOffsetMinutes: 90,
            globalRemCycleMinutes: 90,
            weekdayFirstRemOffsetMinutes: nil,
            weekdayRemCycleMinutes: nil,
            weekdaySessionCount: 0,
            finalFirstRemOffsetMinutes: 90,
            finalRemCycleMinutes: 90,
            predictedRemCueDates: predictedCueDates
        )
    }
}
