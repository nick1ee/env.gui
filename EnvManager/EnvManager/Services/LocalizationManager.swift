import SwiftUI

final class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()

    @Published var currentLanguage: LanguagePreference {
        didSet {
            UserDefaults.standard.set(currentLanguage.rawValue, forKey: "languagePreference")
        }
    }

    private init() {
        let raw = UserDefaults.standard.string(forKey: "languagePreference") ?? LanguagePreference.english.rawValue
        self.currentLanguage = LanguagePreference(rawValue: raw) ?? .english
    }

    subscript(_ key: String) -> String {
        let table = currentLanguage == .english ? Self.en : Self.zhHant
        return table[key] ?? key
    }

    func format(_ key: String, _ args: CVarArg...) -> String {
        let template = self[key]
        return String(format: template, arguments: args)
    }

    // MARK: - English

    static let en: [String: String] = [
        // Common
        "common.ok": "OK",
        "common.cancel": "Cancel",
        "common.add": "Add",
        "common.save": "Save",
        "common.delete": "Delete",
        "common.edit": "Edit",
        "common.error": "Error",
        "common.settings": "Settings",
        "common.discard": "Discard",
        "common.reload": "Reload",
        "common.recreate": "Recreate",
        "common.name": "Name",
        "common.value": "Value",
        "common.empty": "(empty)",

        // App
        "app.title": "EnvManager",

        // Sidebar
        "sidebar.shellConfig": "Shell Config",
        "sidebar.collections": "Variable Collections",
        "sidebar.globalEnv": "Global Variable",
        "sidebar.aliases": "Aliases",
        "sidebar.functions": "Functions",

        // Global Variable
        "globalEnv.title": "Global Variable",
        "globalEnv.noVariableFound": "No Variable Found",
        "globalEnv.applyError": "Apply Error",
        "globalEnv.appConfig": "App Config",
        "globalEnv.systemConfig": "System Config",
        "globalEnv.addVariable": "Add Variable",

        // Section
        "section.noVariableFound": "No Variable Found",
        "section.readOnly": "This file is read-only",
        "section.fileChanged": "File changed externally.",

        // Pending Changes
        "pending.singular": "%d pending change",
        "pending.plural": "%d pending changes",
        "pending.applyChanges": "Apply Changes",

        // Settings
        "settings.title": "Settings",
        "settings.appearance": "Appearance",
        "settings.language": "Language",

        // Appearance
        "appearance.light": "Light",
        "appearance.dark": "Dark",
        "appearance.system": "System",

        // Language
        "language.english": "English",
        "language.traditionalChinese": "繁體中文",

        // Onboarding
        "onboarding.welcome": "Welcome to EnvManager",
        "onboarding.step1": "Creates ~/.env_gui_config to store your environment variables, aliases, and functions",
        "onboarding.step2": "Adds source ~/.env_gui_config to ~/.zprofile (created if needed)",
        "onboarding.step3": "If ~/.zshrc exists, the source line is added there too",
        "onboarding.step4": "Nothing else is modified — your existing shell files stay intact",
        "onboarding.setupComplete": "Setup complete! Restart your terminal to load the config.",
        "onboarding.getStarted": "Get Started",
        "onboarding.setUpNow": "Set Up Now",

        // Aliases
        "aliases.title": "Aliases",
        "aliases.noAliases": "No Aliases",
        "aliases.description": "Add shell aliases to get started.",
        "aliases.addAlias": "Add Alias",
        "aliases.editAlias": "Edit Alias",
        "aliases.command": "Command",
        "aliases.appConfig": "App Config",
        "aliases.systemConfig": "System Config",

        // Functions
        "functions.title": "Functions",
        "functions.noFunctions": "No Functions",
        "functions.description": "Add shell functions to get started.",
        "functions.addFunction": "Add Function",
        "functions.editFunction": "Edit Function",
        "functions.body": "Body",
        "functions.appConfig": "App Config",
        "functions.systemConfig": "System Config",

        // Collections
        "collections.title": "Variable Collections",
        "collections.newCollection": "New Collection",
        "collections.collectionName": "Collection Name",
        "collections.collectionNamePlaceholder": "My Environment",
        "collections.createEmpty": "Create Empty",
        "collections.importFromEnv": "Import from .env",
        "collections.noCollections": "No Collections",
        "collections.noCollectionsDesc": "Create a collection to get started.",
        "collections.deleteCollection": "Delete",
        "collections.renameCollection": "Rename",
        "collections.exportSection": "Export as .env",
        "collections.addSection": "New Section",
        "collections.importSection": "Import .env",
        "collections.sectionName": "Section Name",
        "collections.sectionNamePlaceholder": "API Keys",
        "collections.deleteSection": "Delete Section",
        "collections.renameSection": "Rename Section",
        "collections.addVariable": "Add Variable",
        "collections.variableCount": "%d variable(s)",
        "collections.sectionCount": "%d section(s)",
        "collections.noSections": "No sections yet.",
        "collections.noSectionsDesc": "Create a section or import from .env to get started.",
        "collections.chooseImportFile": "Choose a .env file to import",

        // Add Variable
        "addVar.title": "Add Environment Variable",
        "addVar.keyPlaceholder": "KEY_NAME",

        // Import Preview
        "import.title": "Import Preview",
        "import.changesSingular": "%d change will be applied",
        "import.changesPlural": "%d changes will be applied",
        "import.new": "New",
        "import.conflicts": "Conflicts",
        "import.identical": "Identical",
        "import.acceptAllNew": "Accept All New",
        "import.apply": "Apply",

        // Sensitive
        "sensitive.show": "Show value",
        "sensitive.hide": "Hide value",

        // EnvVariableRow
        "envRow.global": "Global",

        // Validation
        "validation.emptyKey": "Variable name cannot be empty.",
        "validation.invalidKey": "'%@' is not a valid variable name. Use letters, digits, and underscores only, starting with a letter or underscore.",
        "validation.emptyAliasName": "Alias name cannot be empty.",
        "validation.invalidAliasName": "'%@' is not a valid alias name. Use letters, digits, hyphens, and underscores.",
        "validation.emptyAliasCommand": "Alias command cannot be empty.",
        "validation.emptyFunctionName": "Function name cannot be empty.",
        "validation.invalidFunctionName": "'%@' is not a valid function name. Use letters, digits, and underscores, starting with a letter or underscore.",
        "validation.emptyFunctionBody": "Function body cannot be empty.",
    ]

    // MARK: - Traditional Chinese

    static let zhHant: [String: String] = [
        // Common
        "common.ok": "確定",
        "common.cancel": "取消",
        "common.add": "新增",
        "common.save": "儲存",
        "common.delete": "刪除",
        "common.edit": "編輯",
        "common.error": "錯誤",
        "common.settings": "設定",
        "common.discard": "捨棄",
        "common.reload": "重新載入",
        "common.recreate": "重新建立",
        "common.name": "名稱",
        "common.value": "值",
        "common.empty": "（空值）",

        // App
        "app.title": "EnvManager",

        // Sidebar
        "sidebar.shellConfig": "系統設定",
        "sidebar.collections": "變數集合",
        "sidebar.globalEnv": "全域變數",
        "sidebar.aliases": "別名",
        "sidebar.functions": "方法",

        // Global Variable
        "globalEnv.title": "全域變數",
        "globalEnv.noVariableFound": "找不到任何變數",
        "globalEnv.applyError": "套用錯誤",
        "globalEnv.appConfig": "應用程式設定",
        "globalEnv.systemConfig": "系統設定",
        "globalEnv.addVariable": "新增變數",

        // Section
        "section.noVariableFound": "找不到任何變數",
        "section.readOnly": "此檔案為唯讀",
        "section.fileChanged": "檔案已被外部修改。",

        // Pending Changes
        "pending.singular": "%d 個待套用的變更",
        "pending.plural": "%d 個待套用的變更",
        "pending.applyChanges": "套用變更",

        // Settings
        "settings.title": "設定",
        "settings.appearance": "外觀",
        "settings.language": "語言",

        // Appearance
        "appearance.light": "淺色",
        "appearance.dark": "深色",
        "appearance.system": "系統",

        // Language
        "language.english": "English",
        "language.traditionalChinese": "繁體中文",

        // Onboarding
        "onboarding.welcome": "歡迎使用 EnvManager",
        "onboarding.step1": "建立 ~/.env_gui_config 來儲存您的環境變數、別名和方法",
        "onboarding.step2": "將 source ~/.env_gui_config 加入 ~/.zprofile（如不存在則建立）",
        "onboarding.step3": "若 ~/.zshrc 存在，也會加入 source 指令",
        "onboarding.step4": "不會修改其他任何檔案 — 您現有的 shell 檔案保持不變",
        "onboarding.setupComplete": "設定完成！請重新啟動終端機以載入設定。",
        "onboarding.getStarted": "開始使用",
        "onboarding.setUpNow": "立即設定",

        // Aliases
        "aliases.title": "別名",
        "aliases.noAliases": "沒有別名",
        "aliases.description": "新增 shell 別名以開始使用。",
        "aliases.addAlias": "新增別名",
        "aliases.editAlias": "編輯別名",
        "aliases.command": "指令",
        "aliases.appConfig": "應用程式設定",
        "aliases.systemConfig": "系統設定",

        // Functions
        "functions.title": "方法",
        "functions.noFunctions": "沒有方法",
        "functions.description": "新增 shell 方法以開始使用。",
        "functions.addFunction": "新增方法",
        "functions.editFunction": "編輯方法",
        "functions.body": "內容",
        "functions.appConfig": "應用程式設定",
        "functions.systemConfig": "系統設定",

        // Collections
        "collections.title": "變數集合",
        "collections.newCollection": "新增集合",
        "collections.collectionName": "集合名稱",
        "collections.collectionNamePlaceholder": "我的環境",
        "collections.createEmpty": "建立空白集合",
        "collections.importFromEnv": "從 .env 匯入",
        "collections.noCollections": "沒有集合",
        "collections.noCollectionsDesc": "建立集合以開始使用。",
        "collections.deleteCollection": "刪除",
        "collections.renameCollection": "重新命名",
        "collections.exportSection": "匯出為 .env",
        "collections.addSection": "新增區段",
        "collections.importSection": "匯入 .env",
        "collections.sectionName": "區段名稱",
        "collections.sectionNamePlaceholder": "API 金鑰",
        "collections.deleteSection": "刪除區段",
        "collections.renameSection": "重新命名區段",
        "collections.addVariable": "新增變數",
        "collections.variableCount": "%d 個變數",
        "collections.sectionCount": "%d 個區段",
        "collections.noSections": "尚無區段。",
        "collections.noSectionsDesc": "建立區段或從 .env 匯入以開始使用。",
        "collections.chooseImportFile": "選擇要匯入的 .env 檔案",

        // Add Variable
        "addVar.title": "新增環境變數",
        "addVar.keyPlaceholder": "KEY_NAME",

        // Import Preview
        "import.title": "匯入預覽",
        "import.changesSingular": "將套用 %d 個變更",
        "import.changesPlural": "將套用 %d 個變更",
        "import.new": "新增",
        "import.conflicts": "衝突",
        "import.identical": "相同",
        "import.acceptAllNew": "接受全部新項目",
        "import.apply": "套用",

        // Sensitive
        "sensitive.show": "顯示值",
        "sensitive.hide": "隱藏值",

        // EnvVariableRow
        "envRow.global": "全域",

        // Validation
        "validation.emptyKey": "變數名稱不能為空。",
        "validation.invalidKey": "「%@」不是有效的變數名稱。請使用字母、數字和底線，且須以字母或底線開頭。",
        "validation.emptyAliasName": "別名名稱不能為空。",
        "validation.invalidAliasName": "「%@」不是有效的別名名稱。請使用字母、數字、連字號和底線。",
        "validation.emptyAliasCommand": "別名指令不能為空。",
        "validation.emptyFunctionName": "方法名稱不能為空。",
        "validation.invalidFunctionName": "「%@」不是有效的方法名稱。請使用字母、數字和底線，且須以字母或底線開頭。",
        "validation.emptyFunctionBody": "方法內容不能為空。",
    ]
}
