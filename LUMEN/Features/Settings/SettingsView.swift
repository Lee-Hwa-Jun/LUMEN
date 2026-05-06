//
//  SettingsView.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settingsRows: [AppSettings]

    var body: some View {
        NavigationStack {
            Form {
                Section(L10n.key("settings.remcue.sound.section")) {
                    Picker(L10n.key("settings.remcue.sound.picker"), selection: selectedSoundBinding) {
                        ForEach(RemCueSoundName.allCases) { sound in
                            Text(sound.displayName).tag(sound.rawValue)
                        }
                    }

                    Text(L10n.key("settings.remcue.sound.fallback.note"))
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(L10n.key("settings.title"))
            .task {
                ensureSettings()
            }
        }
    }

    private var selectedSoundBinding: Binding<String> {
        Binding(
            get: {
                settingsRows.first?.selectedRemCueSoundName ?? RemCueSoundName.defaultSound.rawValue
            },
            set: { newValue in
                let settings = ensureSettings()
                settings.selectedRemCueSoundName = newValue
            }
        )
    }

    @discardableResult
    private func ensureSettings() -> AppSettings {
        if let settings = settingsRows.first {
            return settings
        }

        let settings = AppSettings()
        modelContext.insert(settings)
        return settings
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: AppSettings.self, inMemory: true)
}
