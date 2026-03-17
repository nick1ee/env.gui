import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var loc = LocalizationManager.shared
    @State private var isSettingUp = false
    @State private var setupError: String? = nil
    @State private var setupDone = false

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "terminal.fill")
                .font(.system(size: 67))
                .foregroundStyle(Color.accentColor)

            Text(loc["onboarding.welcome"])
                .font(.system(size: 31, weight: .bold))

            VStack(alignment: .leading, spacing: 12) {
                Label(loc["onboarding.step1"], systemImage: "doc.badge.plus")
                Label(loc["onboarding.step2"], systemImage: "terminal")
                Label(loc["onboarding.step3"], systemImage: "terminal.fill")
                Label(loc["onboarding.step4"], systemImage: "lock.shield")
            }
            .font(.system(size: 15))
            .foregroundStyle(.secondary)

            if let error = setupError {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.subheadline)
            }

            if setupDone {
                Label(loc["onboarding.setupComplete"], systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)

                Button(loc["onboarding.getStarted"]) {
                    appState.isSetupComplete = true
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            } else {
                Button {
                    performSetup()
                } label: {
                    if isSettingUp {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Text(loc["onboarding.setUpNow"])
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(isSettingUp)
            }
        }
        .padding(40)
        .frame(width: 480)
    }

    private func performSetup() {
        isSettingUp = true
        setupError = nil
        Task {
            do {
                try SetupService().performSetup(homeDir: URL.homeDirectory)
                await MainActor.run {
                    isSettingUp = false
                    setupDone = true
                }
            } catch {
                await MainActor.run {
                    isSettingUp = false
                    setupError = error.localizedDescription
                }
            }
        }
    }
}
