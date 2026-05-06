//
//  L10n.swift
//  LUMEN
//
//  Created by Codex on 5/4/26.
//

import Foundation
import SwiftUI

nonisolated enum L10n {
    static func key(_ name: String) -> LocalizedStringKey {
        LocalizedStringKey(name)
    }

    static func string(_ name: String) -> String {
        NSLocalizedString(name, comment: "")
    }

    static func string(_ name: String, _ arguments: CVarArg...) -> String {
        String(
            format: NSLocalizedString(name, comment: ""),
            locale: .current,
            arguments: arguments
        )
    }
}
