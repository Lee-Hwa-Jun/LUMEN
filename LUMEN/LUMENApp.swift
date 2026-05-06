//
//  LUMENApp.swift
//  LUMEN
//
//  Created by lee hwa jun on 5/4/26.
//

import SwiftUI
import SwiftData

@main
struct LUMENApp: App {
    private let modelContainer: ModelContainer = {
        let schema = Schema([
            DreamEntry.self,
            DreamSign.self,
            AppSettings.self
        ])

        do {
            return try ModelContainer(for: schema)
        } catch {
            fatalError("Failed to create SwiftData model container: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }
}
