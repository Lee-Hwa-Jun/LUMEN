//
//  DreamJournalView.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import SwiftData
import SwiftUI

struct DreamJournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DreamEntry.dreamDate, order: .reverse) private var entries: [DreamEntry]
    @State private var isShowingNewEntry = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(L10n.key("dream.journal.privacy.note"))
                        .foregroundStyle(.secondary)
                }

                Section(L10n.key("dream.journal.section")) {
                    if entries.isEmpty {
                        ContentUnavailableView(L10n.key("dream.journal.empty"), systemImage: "book.closed")
                    } else {
                        ForEach(entries) { entry in
                            NavigationLink {
                                DreamEntryDetailView(entry: entry)
                            } label: {
                                DreamEntryRow(entry: entry)
                            }
                        }
                        .onDelete(perform: deleteEntries)
                    }
                }
            }
            .navigationTitle(L10n.key("dream.journal.title"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingNewEntry = true
                    } label: {
                        Label(L10n.key("dream.journal.new.button"), systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $isShowingNewEntry) {
                NewDreamEntryView()
            }
        }
    }

    private func deleteEntries(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(entries[index])
        }
    }
}

private struct DreamEntryRow: View {
    let entry: DreamEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.title.isEmpty ? L10n.string("dream.journal.untitled") : entry.title)
                .font(.headline)

            Text(entry.dreamDate.formatted(date: .abbreviated, time: .omitted))
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Label(entry.wasLucid ? L10n.key("dream.journal.lucid") : L10n.key("dream.journal.nonlucid"), systemImage: entry.wasLucid ? "sparkles" : "moon")
                Text(L10n.string("dream.journal.lucidity.value", entry.lucidityLevel))
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}

private struct DreamEntryDetailView: View {
    let entry: DreamEntry

    var body: some View {
        Form {
            Section {
                LabeledContent(L10n.key("dream.journal.date.label"), value: entry.dreamDate.formatted(date: .abbreviated, time: .omitted))
                LabeledContent(L10n.key("dream.journal.lucid.label"), value: entry.wasLucid ? L10n.string("common.yes") : L10n.string("common.no"))
                LabeledContent(L10n.key("dream.journal.lucidity.label"), value: "\(entry.lucidityLevel)")
            }

            Section(L10n.key("dream.journal.body.section")) {
                Text(entry.body.isEmpty ? "-" : entry.body)
            }
        }
        .navigationTitle(entry.title.isEmpty ? L10n.string("dream.journal.untitled") : entry.title)
    }
}

private struct NewDreamEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var dreamDate = Date()
    @State private var title = ""
    @State private var bodyText = ""
    @State private var wasLucid = false
    @State private var lucidityLevel = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker(L10n.key("dream.journal.date.field"), selection: $dreamDate, displayedComponents: .date)
                    TextField(L10n.key("dream.journal.title.placeholder"), text: $title)
                    TextField(L10n.key("dream.journal.body.placeholder"), text: $bodyText, axis: .vertical)
                        .lineLimit(5...12)
                }

                Section(L10n.key("dream.journal.lucid.section")) {
                    Toggle(L10n.key("dream.journal.lucid.toggle"), isOn: $wasLucid)
                    Stepper(L10n.string("dream.journal.lucidity.value", lucidityLevel), value: $lucidityLevel, in: 0...5)
                }
            }
            .navigationTitle(L10n.key("dream.journal.new.title"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.key("common.cancel")) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.key("common.save")) {
                        saveEntry()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func saveEntry() {
        let entry = DreamEntry(
            dreamDate: dreamDate,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            body: bodyText.trimmingCharacters(in: .whitespacesAndNewlines),
            lucidityLevel: lucidityLevel,
            wasLucid: wasLucid
        )
        modelContext.insert(entry)
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    DreamJournalView()
        .modelContainer(for: DreamEntry.self, inMemory: true)
}
