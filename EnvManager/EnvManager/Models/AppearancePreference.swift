import SwiftUI

enum AppearancePreference: String, CaseIterable {
    case light = "light"
    case dark = "dark"
    case system = "system"

    var colorScheme: ColorScheme? {
        switch self {
        case .light: return .light
        case .dark:  return .dark
        case .system: return nil
        }
    }

    var label: String {
        let loc = LocalizationManager.shared
        switch self {
        case .light:  return loc["appearance.light"]
        case .dark:   return loc["appearance.dark"]
        case .system: return loc["appearance.system"]
        }
    }
}
