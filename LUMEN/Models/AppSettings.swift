//
//  AppSettings.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation
import SwiftData

@Model
final class AppSettings {
    var id: UUID
    var preferredLanguageCode: String
    var selectedRemCueSoundName: String
    var remCueOffsetMinutes: Int
    var dreamJournalReminderMinutesAfterWake: Int
    var wakeAlarmEnabled: Bool
    var wakeAlarmStartMinutesAfterMidnight: Int
    var wakeAlarmEndMinutesAfterMidnight: Int

    init(
        id: UUID = UUID(),
        preferredLanguageCode: String = "en",
        selectedRemCueSoundName: String = "default",
        remCueOffsetMinutes: Int = 5,
        dreamJournalReminderMinutesAfterWake: Int = 10,
        wakeAlarmEnabled: Bool = false,
        wakeAlarmStartMinutesAfterMidnight: Int = 6 * 60 + 30,
        wakeAlarmEndMinutesAfterMidnight: Int = 7 * 60 + 30
    ) {
        self.id = id
        self.preferredLanguageCode = preferredLanguageCode
        self.selectedRemCueSoundName = selectedRemCueSoundName
        self.remCueOffsetMinutes = remCueOffsetMinutes
        self.dreamJournalReminderMinutesAfterWake = dreamJournalReminderMinutesAfterWake
        self.wakeAlarmEnabled = wakeAlarmEnabled
        self.wakeAlarmStartMinutesAfterMidnight = wakeAlarmStartMinutesAfterMidnight
        self.wakeAlarmEndMinutesAfterMidnight = wakeAlarmEndMinutesAfterMidnight
    }
}
