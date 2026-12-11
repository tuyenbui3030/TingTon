import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settingsStore: SettingsStore

    var body: some View {
        if settingsStore.settings.hasOnboarded {
            NavigationStack {
                HomeView()
            }
        } else {
            OnboardingView()
        }
    }
}
