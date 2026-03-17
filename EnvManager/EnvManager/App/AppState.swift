import SwiftUI

@MainActor
final class AppState: ObservableObject {

    // MARK: - Setup state

    @Published var isSetupComplete: Bool = false

    // MARK: - Global config data

    @Published var globalVariables: [EnvironmentVariable] = []
    @Published var aliases: [ShellAlias] = []
    @Published var functions: [ShellFunction] = []

    // MARK: - Project files

    @Published var activeProjectFile: URL? = nil
    @Published var projectVariables: [EnvironmentVariable] = []

    // MARK: - UI state

    @Published var errorMessage: String? = nil

    // MARK: - Init

    init() {
        checkSetupStatus()
    }

    // MARK: - Setup

    private let setupService = SetupService()

    private func checkSetupStatus() {
        isSetupComplete = setupService.isSetupComplete(homeDir: URL.homeDirectory)
    }

    func completeSetup() throws {
        try setupService.performSetup(homeDir: URL.homeDirectory)
        isSetupComplete = true
    }

    // MARK: - Error helpers

    func clearError() {
        errorMessage = nil
    }

    func reportError(_ message: String) {
        errorMessage = message
    }
}

// MARK: - SidebarItem

enum SidebarItem: Hashable {
    case tab(SidebarTab)
    case collection(UUID)
}

// MARK: - SidebarTab

enum SidebarTab: String, CaseIterable, Identifiable {
    case globalEnv = "Global ENV"
    case aliases = "Aliases"
    case functions = "Functions"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .globalEnv:  return "globe"
        case .aliases:    return "terminal"
        case .functions:  return "function"
        }
    }

    var localizationKey: String {
        switch self {
        case .globalEnv:  return "sidebar.globalEnv"
        case .aliases:    return "sidebar.aliases"
        case .functions:  return "sidebar.functions"
        }
    }

    var displayName: String {
        LocalizationManager.shared[localizationKey]
    }
}
