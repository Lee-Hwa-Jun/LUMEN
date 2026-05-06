//
//  HomeDashboardView.swift
//  LUMEN
//
//  Created by Codex on 5/6/26.
//

import SwiftData
import SwiftUI

struct HomeDashboardView: View {
    @Binding var selectedTab: AppTab

    private let notificationScheduler: any NotificationScheduler

    @Query(sort: \DreamEntry.dreamDate, order: .reverse) private var dreamEntries: [DreamEntry]
    @Query(sort: \DreamSign.score, order: .reverse) private var dreamSigns: [DreamSign]
    @Query private var settingsRows: [AppSettings]

    @State private var pendingRemCueCount = 0

    init(
        selectedTab: Binding<AppTab>,
        notificationScheduler: any NotificationScheduler = LiveNotificationScheduler()
    ) {
        self._selectedTab = selectedTab
        self.notificationScheduler = notificationScheduler
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    todaySleepPatternCard
                    alarmStatusCard
                    dreamSignsCard
                    quickActions
                    journalSnapshot
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(L10n.key("home.title"))
            .task {
                pendingRemCueCount = await notificationScheduler.pendingRemCueNotificationCount()
            }
        }
    }

    private var todaySleepPatternCard: some View {
        DashboardCardButton {
            selectedTab = .sleepAnalysis
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                DashboardHeader(
                    title: L10n.string("home.sleep.card.title"),
                    subtitle: L10n.string("home.sleep.card.subtitle"),
                    systemImage: "waveform.path.ecg"
                )

                SleepCueTimelineView(cueDates: predictedCueDates)
                    .frame(height: 96)

                Text(L10n.string("home.sleep.card.footer", predictedCueDates.count))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var alarmStatusCard: some View {
        DashboardCardButton {
            selectedTab = .remCue
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                DashboardHeader(
                    title: L10n.string("home.alarm.card.title"),
                    subtitle: L10n.string("home.alarm.card.subtitle"),
                    systemImage: "bell.badge"
                )

                HStack(spacing: 12) {
                    DashboardMetric(
                        value: "\(pendingRemCueCount)",
                        label: L10n.string("home.alarm.pending.remcue")
                    )

                    DashboardMetric(
                        value: wakeAlarmStatusText,
                        label: L10n.string("home.alarm.wake.status")
                    )
                }
            }
        }
    }

    private var dreamSignsCard: some View {
        DashboardCardButton {
            selectedTab = .dreamSigns
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                DashboardHeader(
                    title: L10n.string("home.dream.signs.card.title"),
                    subtitle: L10n.string("home.dream.signs.card.subtitle"),
                    systemImage: "tag"
                )

                if visibleDreamSigns.isEmpty {
                    Text(L10n.key("home.dream.signs.empty"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    FlowTermsView(terms: visibleDreamSigns.prefix(6).map(\.term))
                }
            }
        }
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.key("home.quick.actions.title"))
                .font(.headline)

            HStack(spacing: 12) {
                Button {
                    selectedTab = .dreamJournal
                } label: {
                    Label(L10n.key("home.quick.dream.journal"), systemImage: "book")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    selectedTab = .dreamSigns
                } label: {
                    Label(L10n.key("home.quick.dream.signs"), systemImage: "tag")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var journalSnapshot: some View {
        DashboardCardButton {
            selectedTab = .dreamJournal
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                DashboardHeader(
                    title: L10n.string("home.journal.card.title"),
                    subtitle: L10n.string("home.journal.card.subtitle"),
                    systemImage: "sparkles"
                )

                HStack(spacing: 12) {
                    DashboardMetric(
                        value: "\(dreamEntries.count)",
                        label: L10n.string("home.journal.entry.count")
                    )

                    DashboardMetric(
                        value: "\(dreamEntries.filter(\.wasLucid).count)",
                        label: L10n.string("home.journal.lucid.count")
                    )
                }
            }
        }
    }

    private var settings: AppSettings? {
        settingsRows.first
    }

    private var predictedCueDates: [Date] {
        RemCueSchedule.predictedCueDates(
            targetSleepStart: RemCueSchedule.nextTargetSleepStart(),
            cueOffsetMinutes: settings?.remCueOffsetMinutes ?? 5
        )
    }

    private var visibleDreamSigns: [DreamSign] {
        dreamSigns
            .filter { !$0.isHidden }
            .sorted { lhs, rhs in
                if lhs.score == rhs.score {
                    return lhs.term < rhs.term
                }

                return lhs.score > rhs.score
            }
    }

    private var wakeAlarmStatusText: String {
        settings?.wakeAlarmEnabled == true
            ? L10n.string("common.on")
            : L10n.string("common.off")
    }
}

private struct DashboardCardButton<Content: View>: View {
    let action: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        Button(action: action) {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

private struct DashboardHeader: View {
    let title: String
    let subtitle: String
    let systemImage: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
    }
}

private struct DashboardMetric: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title2.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct SleepCueTimelineView: View {
    let cueDates: [Date]

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let sleepStart = RemCueSchedule.nextTargetSleepStart()
            let sleepEnd = sleepStart.addingTimeInterval(8 * 60 * 60)

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(.blue.opacity(0.12))

                ForEach(0..<4, id: \.self) { index in
                    let x = width * CGFloat(index) / 3
                    Rectangle()
                        .fill(.white.opacity(0.6))
                        .frame(width: 1)
                        .offset(x: x)
                }

                ForEach(cueDates, id: \.self) { date in
                    let ratio = date.timeIntervalSince(sleepStart) / sleepEnd.timeIntervalSince(sleepStart)
                    let x = min(max(CGFloat(ratio) * width, 0), width)
                    Capsule()
                        .fill(.purple)
                        .frame(width: 6, height: height - 24)
                        .offset(x: x)
                }
            }
        }
        .accessibilityLabel(L10n.key("home.sleep.card.title"))
    }
}

private struct FlowTermsView: View {
    let terms: [String]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 86), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(terms, id: \.self) { term in
                Text(term)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity)
                    .background(Color(.tertiarySystemGroupedBackground), in: Capsule())
            }
        }
    }
}

#Preview {
    @Previewable @State var selectedTab: AppTab = .home

    HomeDashboardView(
        selectedTab: $selectedTab,
        notificationScheduler: PreviewDashboardNotificationScheduler()
    )
    .modelContainer(for: [AppSettings.self, DreamEntry.self, DreamSign.self], inMemory: true)
}

private struct PreviewDashboardNotificationScheduler: NotificationScheduler {
    func requestAuthorization() async throws -> Bool { true }

    func scheduleRemCueNotifications(
        on cueDates: [Date],
        soundName: RemCueSoundName
    ) async throws -> [RemCueNotificationRequest] {
        RemCueSchedule.notificationRequests(cueDates: cueDates, soundName: soundName)
    }

    func pendingRemCueNotificationCount() async -> Int { 3 }

    func cancelPendingRemCueNotifications() async {}

    func scheduleWakeAlarmNotification(on fireDate: Date) async throws -> WakeAlarmNotificationRequest {
        WakeAlarmSchedule.notificationRequest(fireDate: fireDate, now: .distantPast)!
    }

    func cancelPendingWakeAlarmNotifications() async {}
}
