//
//  DreamSignExtractor.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation

nonisolated struct DreamTextEntry: Equatable {
    let title: String
    let body: String
    let dreamDate: Date

    init(title: String, body: String, dreamDate: Date) {
        self.title = title
        self.body = body
        self.dreamDate = dreamDate
    }

    init(entry: DreamEntry) {
        self.title = entry.title
        self.body = entry.body
        self.dreamDate = entry.dreamDate
    }
}

nonisolated struct DreamSignCandidate: Identifiable, Equatable {
    var id: String { term }

    let term: String
    let occurrenceCount: Int
    let entryCount: Int
    let score: Double
    let lastSeenAt: Date
}

nonisolated struct DreamSignExtractor {
    private let stopwords: Set<String>

    init(extraStopwords: Set<String> = []) {
        self.stopwords = Self.defaultStopwords.union(extraStopwords.map { $0.lowercased() })
    }

    func extract(from entries: [DreamTextEntry]) -> [DreamSignCandidate] {
        guard entries.count >= 2 else {
            return []
        }

        var occurrenceCounts: [String: Int] = [:]
        var entryCounts: [String: Int] = [:]
        var lastSeenDates: [String: Date] = [:]

        for entry in entries {
            let tokens = tokenize("\(entry.title) \(entry.body)")
            let uniqueTerms = Set(tokens)

            for token in tokens {
                occurrenceCounts[token, default: 0] += 1
                lastSeenDates[token] = max(lastSeenDates[token] ?? entry.dreamDate, entry.dreamDate)
            }

            for term in uniqueTerms {
                entryCounts[term, default: 0] += 1
            }
        }

        return occurrenceCounts.compactMap { term, occurrenceCount in
            let entryCount = entryCounts[term, default: 0]
            guard entryCount >= 2, let lastSeenAt = lastSeenDates[term] else {
                return nil
            }

            return DreamSignCandidate(
                term: term,
                occurrenceCount: occurrenceCount,
                entryCount: entryCount,
                score: score(entryCount: entryCount, occurrenceCount: occurrenceCount, totalEntryCount: entries.count),
                lastSeenAt: lastSeenAt
            )
        }
        .sorted { lhs, rhs in
            if lhs.score == rhs.score {
                return lhs.term < rhs.term
            }

            return lhs.score > rhs.score
        }
    }

    func tokenize(_ text: String) -> [String] {
        text
            .lowercased()
            .split { character in
                !character.unicodeScalars.allSatisfy { scalar in
                    CharacterSet.alphanumerics.contains(scalar)
                }
            }
            .map(String.init)
            .map(normalizedToken)
            .filter { token in
                token.count >= 2 && !stopwords.contains(token)
            }
    }

    private func normalizedToken(_ token: String) -> String {
        token.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func score(entryCount: Int, occurrenceCount: Int, totalEntryCount: Int) -> Double {
        let entryCoverage = Double(entryCount) / Double(max(totalEntryCount, 1))
        let occurrenceBoost = log(Double(occurrenceCount) + 1) / 10
        return entryCoverage + occurrenceBoost
    }
}

nonisolated private extension DreamSignExtractor {
    static let defaultStopwords: Set<String> = [
        "a", "an", "and", "are", "as", "at", "be", "but", "by", "for", "from",
        "had", "has", "have", "he", "her", "his", "i", "in", "is", "it", "me",
        "my", "of", "on", "or", "our", "she", "that", "the", "their", "then",
        "there", "they", "this", "to", "was", "we", "were", "with", "you",
        "그리고", "그러나", "나는", "내가", "너무", "다시", "더", "에서", "으로",
        "은", "는", "이", "가", "을", "를", "에", "와", "과", "도", "로",
        "꿈", "꿈에서", "있었다", "했다", "하는", "하고", "같은"
    ]
}
