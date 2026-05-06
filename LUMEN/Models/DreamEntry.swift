//
//  DreamEntry.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation
import SwiftData

@Model
final class DreamEntry {
    var id: UUID
    var createdAt: Date
    var dreamDate: Date
    var title: String
    var body: String
    var lucidityLevel: Int
    var wasLucid: Bool
    private var moodTagsJSON: String?
    private var acceptedDreamSignTermsJSON: String?

    var moodTags: [String] {
        get { Self.decodeStringArray(from: moodTagsJSON) }
        set { moodTagsJSON = Self.encodeStringArray(newValue) }
    }

    var acceptedDreamSignTerms: [String] {
        get { Self.decodeStringArray(from: acceptedDreamSignTermsJSON) }
        set { acceptedDreamSignTermsJSON = Self.encodeStringArray(newValue) }
    }

    init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        dreamDate: Date = .now,
        title: String = "",
        body: String = "",
        lucidityLevel: Int = 0,
        wasLucid: Bool = false,
        moodTags: [String] = [],
        acceptedDreamSignTerms: [String] = []
    ) {
        self.id = id
        self.createdAt = createdAt
        self.dreamDate = dreamDate
        self.title = title
        self.body = body
        self.lucidityLevel = lucidityLevel
        self.wasLucid = wasLucid
        self.moodTagsJSON = Self.encodeStringArray(moodTags)
        self.acceptedDreamSignTermsJSON = Self.encodeStringArray(acceptedDreamSignTerms)
    }

    private static func encodeStringArray(_ values: [String]) -> String {
        guard let data = try? JSONEncoder().encode(values),
              let string = String(data: data, encoding: .utf8) else {
            return "[]"
        }

        return string
    }

    private static func decodeStringArray(from string: String?) -> [String] {
        guard let string,
              let data = string.data(using: .utf8),
              let values = try? JSONDecoder().decode([String].self, from: data) else {
            return []
        }

        return values
    }
}
