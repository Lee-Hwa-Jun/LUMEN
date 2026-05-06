//
//  DreamSignsView.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import SwiftData
import SwiftUI

struct DreamSignsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DreamEntry.dreamDate, order: .reverse) private var entries: [DreamEntry]
    @Query(sort: \DreamSign.term) private var signs: [DreamSign]

    @State private var manualTerm = ""
    @State private var statusMessage = L10n.string("dream.signs.initial.note")

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(statusMessage)
                        .foregroundStyle(.secondary)

                    Button(L10n.key("dream.signs.refresh.button")) {
                        refreshCandidates()
                    }
                    .disabled(entries.count < 2)
                }

                Section(L10n.key("dream.signs.manual.section")) {
                    TextField(L10n.key("dream.signs.term.placeholder"), text: $manualTerm)
                    Button(L10n.key("common.add")) {
                        addManualDreamSign()
                    }
                    .disabled(normalizedManualTerm.isEmpty)
                }

                Section(L10n.key("dream.signs.candidates.section")) {
                    if visibleSigns.isEmpty {
                        ContentUnavailableView(L10n.key("dream.signs.empty"), systemImage: "tag")
                    } else {
                        ForEach(visibleSigns) { sign in
                            DreamSignRow(sign: sign) {
                                sign.isHidden = true
                                try? modelContext.save()
                            } onDelete: {
                                modelContext.delete(sign)
                                try? modelContext.save()
                            }
                        }
                    }
                }
            }
            .navigationTitle(L10n.key("dream.signs.title"))
            .task {
                if entries.count >= 2 && signs.isEmpty {
                    refreshCandidates()
                }
            }
        }
    }

    private var visibleSigns: [DreamSign] {
        signs
            .filter { !$0.isHidden }
            .sorted { lhs, rhs in
                if lhs.score == rhs.score {
                    return lhs.term < rhs.term
                }

                return lhs.score > rhs.score
            }
    }

    private var normalizedManualTerm: String {
        manualTerm
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }

    @MainActor
    private func refreshCandidates() {
        let candidates = DreamSignExtractor()
            .extract(from: entries.map(DreamTextEntry.init(entry:)))

        for candidate in candidates {
            if let existingSign = signs.first(where: { $0.term == candidate.term }) {
                existingSign.occurrenceCount = candidate.occurrenceCount
                existingSign.entryCount = candidate.entryCount
                existingSign.score = candidate.score
                existingSign.lastSeenAt = candidate.lastSeenAt
            } else {
                modelContext.insert(
                    DreamSign(
                        term: candidate.term,
                        lastSeenAt: candidate.lastSeenAt,
                        occurrenceCount: candidate.occurrenceCount,
                        entryCount: candidate.entryCount,
                        score: candidate.score
                    )
                )
            }
        }

        try? modelContext.save()
        statusMessage = candidates.isEmpty
            ? L10n.string("dream.signs.refresh.empty")
            : L10n.string("dream.signs.refresh.success", candidates.count)
    }

    @MainActor
    private func addManualDreamSign() {
        let term = normalizedManualTerm
        guard !term.isEmpty else {
            return
        }

        if let existingSign = signs.first(where: { $0.term == term }) {
            existingSign.isHidden = false
            existingSign.isUserCreated = true
        } else {
            modelContext.insert(
                DreamSign(
                    term: term,
                    occurrenceCount: 0,
                    entryCount: 0,
                    score: 0,
                    isUserCreated: true
                )
            )
        }

        manualTerm = ""
        try? modelContext.save()
    }
}

private struct DreamSignRow: View {
    let sign: DreamSign
    let onHide: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(sign.term)
                    .font(.headline)
                Spacer()
                if sign.isUserCreated {
                    Text(L10n.key("dream.signs.manual.badge"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            HStack {
                LabeledContent(L10n.key("dream.signs.entry.count"), value: "\(sign.entryCount)")
                LabeledContent(L10n.key("dream.signs.occurrence.count"), value: "\(sign.occurrenceCount)")
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            HStack {
                Button(L10n.key("dream.signs.hide.button")) {
                    onHide()
                }

                Button(L10n.key("common.delete"), role: .destructive) {
                    onDelete()
                }
            }
            .buttonStyle(.borderless)
        }
    }
}

#Preview {
    DreamSignsView()
        .modelContainer(for: [DreamEntry.self, DreamSign.self], inMemory: true)
}
