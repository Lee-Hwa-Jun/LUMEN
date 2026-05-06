//
//  ContentView.swift
//  LUMEN
//
//  Created by lee hwa jun on 5/4/26.
//

import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case home
    case sleepAnalysis
    case remCue
    case wakeAlarm
    case dreamJournal
    case dreamSigns
    case settings
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeDashboardView(selectedTab: $selectedTab)
            .tabItem {
                Label(L10n.key("tab.home"), systemImage: "house")
            }
            .tag(AppTab.home)

            SleepAnalysisView()
                .tabItem {
                    Label(L10n.key("tab.sleep.analysis"), systemImage: "bed.double")
                }
                .tag(AppTab.sleepAnalysis)

            RemCueView()
                .tabItem {
                    Label(L10n.key("tab.remcue"), systemImage: "bell.badge")
                }
                .tag(AppTab.remCue)

            WakeAlarmView()
                .tabItem {
                    Label(L10n.key("tab.wake.alarm"), systemImage: "alarm")
                }
                .tag(AppTab.wakeAlarm)

            DreamJournalView()
                .tabItem {
                    Label(L10n.key("tab.dream.journal"), systemImage: "book")
                }
                .tag(AppTab.dreamJournal)

            DreamSignsView()
                .tabItem {
                    Label(L10n.key("tab.dream.signs"), systemImage: "tag")
                }
                .tag(AppTab.dreamSigns)

            SettingsView()
                .tabItem {
                    Label(L10n.key("tab.settings"), systemImage: "gearshape")
                }
                .tag(AppTab.settings)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [AppSettings.self, DreamEntry.self, DreamSign.self], inMemory: true)
}
