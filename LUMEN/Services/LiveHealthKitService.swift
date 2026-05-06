//
//  LiveHealthKitService.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation
import HealthKit

nonisolated final class LiveHealthKitService: HealthKitService {
    private let healthStore: HKHealthStore

    init(healthStore: HKHealthStore = HKHealthStore()) {
        self.healthStore = healthStore
    }

    var isHealthDataAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    func requestSleepAnalysisAuthorization() async throws {
        guard isHealthDataAvailable else {
            throw HealthKitServiceError.unavailable
        }

        let sleepType = try sleepAnalysisType()

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            healthStore.requestAuthorization(toShare: [], read: [sleepType]) { success, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                if success {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: HealthKitServiceError.unavailable)
                }
            }
        }
    }

    func fetchSleepAnalysisSamples(days: Int) async throws -> [SleepAnalysisSample] {
        guard days > 0 else {
            throw HealthKitServiceError.invalidDayRange
        }

        guard isHealthDataAvailable else {
            throw HealthKitServiceError.unavailable
        }

        let sleepType = try sleepAnalysisType()

        let now = Date()
        guard let startDate = Calendar.current.date(byAdding: .day, value: -days, to: now) else {
            throw HealthKitServiceError.invalidDayRange
        }

        let predicate = HKQuery.predicateForSamples(
            withStart: startDate,
            end: now,
            options: []
        )
        let sortDescriptor = NSSortDescriptor(
            key: HKSampleSortIdentifierStartDate,
            ascending: false
        )

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: mapHealthKitError(error))
                    return
                }

                let sleepSamples = (samples as? [HKCategorySample] ?? []).map {
                    SleepAnalysisSample(
                        id: $0.uuid,
                        startDate: $0.startDate,
                        endDate: $0.endDate,
                        value: $0.value
                    )
                }
                continuation.resume(returning: sleepSamples)
            }

            healthStore.execute(query)
        }
    }

    private func sleepAnalysisType() throws -> HKCategoryType {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            throw HealthKitServiceError.sleepAnalysisTypeUnavailable
        }

        return sleepType
    }
}

private func mapHealthKitError(_ error: Error) -> Error {
    guard let healthKitError = error as? HKError else {
        return HealthKitServiceError.queryFailed
    }

    switch healthKitError.code {
    case .errorAuthorizationNotDetermined:
        return HealthKitServiceError.authorizationNotDetermined
    case .errorAuthorizationDenied:
        return HealthKitServiceError.authorizationDenied
    default:
        return HealthKitServiceError.queryFailed
    }
}
