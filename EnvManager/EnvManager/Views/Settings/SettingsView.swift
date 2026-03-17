import SwiftUI

struct SettingsView: View {
    @Binding var isPresented: Bool
    @ObservedObject private var loc = LocalizationManager.shared
    @AppStorage("appearancePreference") private var appearancePreference: String = AppearancePreference.system.rawValue

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(loc["settings.title"])
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Button {
                    isPresented = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            Form {
                Section(loc["settings.appearance"]) {
                    Picker(loc["settings.appearance"], selection: $appearancePreference) {
                        ForEach(AppearancePreference.allCases, id: \.rawValue) { pref in
                            Text(pref.label).tag(pref.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }

                Section(loc["settings.language"]) {
                    Picker(loc["settings.language"], selection: Binding(
                        get: { loc.currentLanguage },
                        set: { loc.currentLanguage = $0 }
                    )) {
                        ForEach(LanguagePreference.allCases, id: \.rawValue) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 360, height: 260)
    }
}
