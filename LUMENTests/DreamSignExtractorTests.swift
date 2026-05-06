//
//  DreamSignExtractorTests.swift
//  LUMENTests
//
//  Created by Codex on 5/4/26.
//

import Foundation
import Testing
@testable import LUMEN

struct DreamSignExtractorTests {
    @Test func returnsNoCandidatesWhenEntryCountIsLessThanTwo() {
        let extractor = DreamSignExtractor()

        let candidates = extractor.extract(from: [
            DreamTextEntry(
                title: "Ocean",
                body: "I saw a blue ocean.",
                dreamDate: Date(timeIntervalSince1970: 1_775_088_000)
            )
        ])

        #expect(candidates.isEmpty)
    }

    @Test func extractsTermsThatAppearAcrossAtLeastTwoEntries() throws {
        let extractor = DreamSignExtractor()
        let entries = [
            DreamTextEntry(
                title: "Ocean door",
                body: "The ocean appeared behind a glass door.",
                dreamDate: Date(timeIntervalSince1970: 1_775_088_000)
            ),
            DreamTextEntry(
                title: "Flying over ocean",
                body: "I found another ocean and a silver door.",
                dreamDate: Date(timeIntervalSince1970: 1_775_174_400)
            ),
            DreamTextEntry(
                title: "Train",
                body: "A train station was bright.",
                dreamDate: Date(timeIntervalSince1970: 1_775_260_800)
            )
        ]

        let candidates = extractor.extract(from: entries)
        let ocean = try #require(candidates.first { $0.term == "ocean" })
        let door = try #require(candidates.first { $0.term == "door" })

        #expect(ocean.entryCount == 2)
        #expect(ocean.occurrenceCount == 4)
        #expect(door.entryCount == 2)
        #expect(door.occurrenceCount == 3)
        #expect(candidates.allSatisfy { $0.term != "the" })
        #expect(candidates.allSatisfy { $0.entryCount >= 2 })
    }

    @Test func tokenizesKoreanAndEnglishTextWithBasicStopwordRemoval() {
        let extractor = DreamSignExtractor()
        let entries = [
            DreamTextEntry(
                title: "바다 flying",
                body: "나는 바다 위를 flying 했다.",
                dreamDate: Date(timeIntervalSince1970: 1_775_088_000)
            ),
            DreamTextEntry(
                title: "바다 문",
                body: "바다 근처에서 flying 느낌이 있었다.",
                dreamDate: Date(timeIntervalSince1970: 1_775_174_400)
            )
        ]

        let candidates = extractor.extract(from: entries)
        let terms = Set(candidates.map(\.term))

        #expect(terms.contains("바다"))
        #expect(terms.contains("flying"))
        #expect(!terms.contains("나는"))
    }

    @Test func scoreIncreasesWithEntryCoverageAndOccurrenceCount() throws {
        let extractor = DreamSignExtractor()
        let entries = [
            DreamTextEntry(title: "sky", body: "sky river", dreamDate: Date(timeIntervalSince1970: 1)),
            DreamTextEntry(title: "sky", body: "river", dreamDate: Date(timeIntervalSince1970: 2)),
            DreamTextEntry(title: "sky", body: "mountain", dreamDate: Date(timeIntervalSince1970: 3))
        ]

        let candidates = extractor.extract(from: entries)
        let sky = try #require(candidates.first { $0.term == "sky" })
        let river = try #require(candidates.first { $0.term == "river" })

        #expect(sky.entryCount == 3)
        #expect(river.entryCount == 2)
        #expect(sky.score > river.score)
        #expect(sky.lastSeenAt == Date(timeIntervalSince1970: 3))
    }
}
