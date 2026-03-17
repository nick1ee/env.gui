import SwiftUI

struct MainWindowView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var loc = LocalizationManager.shared
    @StateObject private var collectionService = ProjectCollectionService()
    @AppStorage("appearancePreference") private var appearancePreferenceRaw: String = AppearancePreference.system.rawValue
    @State private var showSettings = false
    @State private var isCreatingCollection = false
    @State private var selectedItem: SidebarItem = .tab(.globalEnv)
    @State private var renamingCollection: ProjectEnvCollection? = nil
    @State private var renameText = ""

    private var appearancePreference: AppearancePreference {
        AppearancePreference(rawValue: appearancePreferenceRaw) ?? .system
    }

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            detailView
        }
        .preferredColorScheme(appearancePreference.colorScheme)
        .sheet(isPresented: Binding(
            get: { !appState.isSetupComplete },
            set: { _ in }
        )) {
            OnboardingView()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(isPresented: $showSettings)
        }
        .sheet(isPresented: $isCreatingCollection) {
            CreateCollectionSheet(service: collectionService) { newID in
                selectedItem = .collection(newID)
            }
        }
        .alert(loc["collections.renameCollection"], isPresented: Binding(
            get: { renamingCollection != nil },
            set: { if !$0 { renamingCollection = nil } }
        )) {
            TextField(loc["collections.collectionNamePlaceholder"], text: $renameText)
            Button(loc["common.cancel"], role: .cancel) { renamingCollection = nil }
            Button(loc["common.save"]) {
                if let col = renamingCollection {
                    let trimmed = renameText.trimmingCharacters(in: .whitespaces)
                    if !trimmed.isEmpty {
                        collectionService.renameCollection(id: col.id, newName: trimmed)
                    }
                }
                renamingCollection = nil
            }
        }
        .alert(loc["common.error"], isPresented: Binding(
            get: { appState.errorMessage != nil },
            set: { if !$0, appState.errorMessage != nil { appState.clearError() } }
        )) {
            Button(loc["common.ok"]) { appState.clearError() }
        } message: {
            Text(appState.errorMessage ?? "")
        }
        .task { collectionService.load() }
        .onAppear {
            if let raw = UserDefaults.standard.string(forKey: "selectedTab"),
               let tab = SidebarTab(rawValue: raw) {
                selectedItem = .tab(tab)
            }
        }
        .onChange(of: selectedItem) { newValue in
            if case .tab(let tab) = newValue {
                UserDefaults.standard.set(tab.rawValue, forKey: "selectedTab")
            }
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        List(selection: $selectedItem) {
            Section(loc["sidebar.shellConfig"]) {
                ForEach(SidebarTab.allCases) { tab in
                    Label(loc[tab.localizationKey], systemImage: tab.systemImage)
                        .tag(SidebarItem.tab(tab))
                        .accessibilityIdentifier("sidebar.\(tab.rawValue)")
                }
            }

            Section {
                ForEach(collectionService.collections) { collection in
                    Label(collection.name, systemImage: "folder")
                        .tag(SidebarItem.collection(collection.id))
                        .accessibilityIdentifier("sidebar.collection.\(collection.name)")
                        .contextMenu {
                            Button(loc["collections.renameCollection"]) {
                                renameText = collection.name
                                renamingCollection = collection
                            }
                            Divider()
                            Button(loc["collections.deleteCollection"], role: .destructive) {
                                if case .collection(let id) = selectedItem, id == collection.id {
                                    selectedItem = .tab(.globalEnv)
                                }
                                collectionService.deleteCollection(id: collection.id)
                            }
                        }
                }
            } header: {
                HStack {
                    Text(loc["sidebar.collections"])
                    Spacer()
                    Button {
                        DispatchQueue.main.async {
                            isCreatingCollection = true
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.accentColor)
                    }
                    .buttonStyle(.plain)
                    .contentShape(Rectangle())
                }
            }
        }
        .listStyle(.sidebar)
        .navigationTitle(loc["app.title"])
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .help(loc["common.settings"])
            }
        }
    }

    // MARK: - Detail

    @ViewBuilder
    private var detailView: some View {
        switch selectedItem {
        case .tab(.globalEnv):
            GlobalEnvView()
        case .tab(.aliases):
            AliasesView()
        case .tab(.functions):
            FunctionsView()
        case .collection(let id):
            CollectionDetailView(collectionID: id, service: collectionService)
                .id(id)
        }
    }
}
