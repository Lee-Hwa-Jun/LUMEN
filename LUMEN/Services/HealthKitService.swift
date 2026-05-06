//
//  HealthKitService.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation

nonisolated struct SleepAnalysisSample: Identifiable, Equatable {
    let id: UUID
    let startDate: Date
    let endDate: Date
    let value: Int

    init(
        id: UUID = UUID(),
        startDate: Date,
        endDate: Date,
        value: Int
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.value = value
    }
}

nonisolated protocol HealthKitService {
    var isHealthDataAvailable: Bool { get }

    func requestSleepAnalysisAuthorization() async throws
    func fetchSleepAnalysisSamples(days: Int) async throws -> [SleepAnalysisSample]
}

enum HealthKitServiceError: LocalizedError {
    case unavailable
    case authorizationNotDetermined
    case authorizationDenied
    case sleepAnalysisTypeUnavailable
    case invalidDayRange
    case queryFailed

    var errorDescription: String? {
        switch self {
        case .unavailable:
            L10n.string("healthkit.error.unavailable")
        case .authorizationNotDetermined:
            L10n.string("healthkit.error.authorization.not.determined")
        case .authorizationDenied:
            L10n.string("healthkit.error.authorization.denied")
        case .sleepAnalysisTypeUnavailable:
            L10n.string("healthkit.error.sleep.analysis.unavailable")
        case .invalidDayRange:
            L10n.string("healthkit.error.invalid.day.range")
        case .queryFailed:
            L10n.string("healthkit.error.query.failed")
        }
    }
}
