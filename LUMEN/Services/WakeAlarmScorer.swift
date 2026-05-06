//
//  WakeAlarmScorer.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation

struct WakeAlarmCandidate: Identifiable, Equatable {
    let id: Date
    let date: Date
    let score: Double
    let remProximityScore: Double
    let progressScore: Double
    let nearestPredictedCueDate: Date?

    init(
        date: Date,
        score: Double,
        remProximityScore: Double,
        progressScore: Double,
        nearestPredictedCueDate: Date?
    ) {
        self.id = date
        self.date = date
        self.score = score
        self.remProximityScore = remProximityScore
        self.progressScore = progressScore
        self.nearestPredictedCueDate = nearestPredictedCueDate
    }
}

struct WakeAlarmScoreResult: Equatable {
    let selectedDate: Date
    let candidates: [WakeAlarmCandidate]
}

struct WakeAlarmScorer {
    private let candidateStepMinutes: Int
    private let remProximityWindowMinutes: Double

    init(candidateStepMinutes: Int = 5, remProximityWindowMinutes: Double = 45) {
        self.candidateStepMinutes = candidateStepMinutes
        self.remProximityWindowMinutes = remProximityWindowMinutes
    }

    func bestAlarmDate(
        in window: ClosedRange<Date>,
        sleepPatternSummary: SleepPatternSummary
    ) -> WakeAlarmScoreResult? {
        guard window.lowerBound <= window.upperBound, candidateStepMinutes > 0 else {
            return nil
        }

        let candidateDates = makeCandidateDates(in: window)
        guard !candidateDates.isEmpty else {
            return nil
        }

        let candidates = candidateDates.map { date in
            let nearestCue = nearestCueDate(to: date, cueDates: sleepPatternSummary.predictedRemCueDates)
            let remScore = nearestCue.map { cueDate in
                let distanceMinutes = abs(date.timeIntervalSince(cueDate)) / 60
                return max(0, 1 - distanceMinutes / remProximityWindowMinutes)
            } ?? 0
            let progressScore = progress(of: date, in: window)
            let fallbackScore = sleepPatternSummary.predictedRemCueDates.isEmpty ? progressScore : 0
            let score = sleepPatternSummary.predictedRemCueDates.isEmpty
                ? fallbackScore
                : remScore * 0.75 + progressScore * 0.25

            return WakeAlarmCandidate(
                date: date,
                score: score,
                remProximityScore: remScore,
                progressScore: progressScore,
                nearestPredictedCueDate: nearestCue
            )
        }

        guard let selected = candidates.max(by: { lhs, rhs in
            if lhs.score == rhs.score {
                return lhs.date > rhs.date
            }

            return lhs.score < rhs.score
        }) else {
            return nil
        }

        return WakeAlarmScoreResult(selectedDate: selected.date, candidates: candidates)
    }

    private func makeCandidateDates(in window: ClosedRange<Date>) -> [Date] {
        var dates: [Date] = []
        var currentDate = window.lowerBound
        let step = TimeInterval(candidateStepMinutes * 60)

        while currentDate <= window.upperBound {
            dates.append(currentDate)
            currentDate = currentDate.addingTimeInterval(step)
        }

        if dates.last != window.upperBound {
            dates.append(window.upperBound)
        }

        return dates
    }

    private func nearestCueDate(to date: Date, cueDates: [Date]) -> Date? {
        cueDates.min { lhs, rhs in
            abs(lhs.timeIntervalSince(date)) < abs(rhs.timeIntervalSince(date))
        }
    }

    private func progress(of date: Date, in window: ClosedRange<Date>) -> Double {
        let duration = window.upperBound.timeIntervalSince(window.lowerBound)
        guard duration > 0 else {
            return 1
        }

        return min(max(date.timeIntervalSince(window.lowerBound) / duration, 0), 1)
    }
}
