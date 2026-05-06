//
//  DreamSign.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation
import SwiftData

@Model
final class DreamSign {
    var id: UUID
    var term: String
    var createdAt: Date
    var lastSeenAt: Date
    var occurrenceCount: Int
    var entryCount: Int
    var score: Double
    var isHidden: Bool
    var isUserCreated: Bool

    init(
        id: UUID = UUID(),
        term: String,
        createdAt: Date = .now,
        lastSeenAt: Date = .now,
        occurrenceCount: Int = 0,
        entryCount: Int = 0,
        score: Double = 0,
        isHidden: Bool = false,
        isUserCreated: Bool = false
    ) {
        self.id = id
        self.term = term
        self.createdAt = createdAt
        self.lastSeenAt = lastSeenAt
        self.occurrenceCount = occurrenceCount
        self.entryCount = entryCount
        self.score = score
        self.isHidden = isHidden
        self.isUserCreated = isUserCreated
    }
}
