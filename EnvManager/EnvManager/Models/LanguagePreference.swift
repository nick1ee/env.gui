import Foundation

enum LanguagePreference: String, CaseIterable {
    case english = "en"
    case traditionalChinese = "zh-Hant"

    var displayName: String {
        switch self {
        case .english: return "English"
        case .traditionalChinese: return "繁體中文"
        }
    }
}
