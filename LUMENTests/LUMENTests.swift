//
//  LUMENTests.swift
//  LUMENTests
//
//  Created by lee hwa jun on 5/4/26.
//

import Testing
import Foundation
import SwiftData
@testable import LUMEN

struct LUMENTests {

    @Test func swiftDataModelsCanBeCreated() throws {
        let schema = Schema([
            DreamEntry.self,
            DreamSign.self,
            AppSettings.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container)

        let entry = DreamEntry(
            dreamDate: Date(timeIntervalSince1970: 1_775_088_000),
            title: "Flying",
            body: "I noticed the sky and became lucid.",
            lucidityLevel: 4,
            wasLucid: true,
            moodTags: ["calm", "curious"],
            acceptedDreamSignTerms: ["sky"]
        )
        let sign = DreamSign(
            term: "sky",
            occurrenceCount: 2,
            entryCount: 2,
            score: 0.8
        )
        let settings = AppSettings(
            preferredLanguageCode: "ko",
            selectedRemCueSoundName: "soft_chime",
            remCueOffsetMinutes: 5,
            dreamJournalReminderMinutesAfterWake: 15,
            wakeAlarmEnabled: true
        )

        context.insert(entry)
        context.insert(sign)
        context.insert(settings)
        try context.save()

        #expect(entry.wasLucid)
        #expect(entry.acceptedDreamSignTerms == ["sky"])
        #expect(sign.term == "sky")
        #expect(settings.preferredLanguageCode == "ko")
    }

    @Test func healthKitServiceProtocolCanBeMocked() async throws {
        let service = MockHealthKitService(samples: [
            SleepAnalysisSample(
                startDate: Date(timeIntervalSince1970: 1_775_088_000),
                endDate: Date(timeIntervalSince1970: 1_775_116_800),
                value: 0
            ),
            SleepAnalysisSample(
                startDate: Date(timeIntervalSince1970: 1_775_174_400),
                endDate: Date(timeIntervalSince1970: 1_775_203_200),
                value: 1
            )
        ])

        try await service.requestSleepAnalysisAuthorization()
        let samples = try await service.fetchSleepAnalysisSamples(days: 30)

        #expect(service.isHealthDataAvailable)
        #expect(samples.count == 2)
    }

}

private struct MockHealthKitService: HealthKitService {
    let samples: [SleepAnalysisSample]
    let isHealthDataAvailable = true

    func requestSleepAnalysisAuthorization() async throws {}

    func fetchSleepAnalysisSamples(days: Int) async throws -> [SleepAnalysisSample] {
        samples
    }
}
