import SwiftUI

@main
struct TingTonApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(model.reminderStore)
                .environmentObject(model.settingsStore)
                .environmentObject(model.soundStore)
                .environmentObject(model.audioPlayer)
                .tint(Color.accentColor)
                .task {
                    // scenePhase does not report the initial .active, so refresh once at launch.
                    await model.refreshOnForeground()
                }
                .onChange(of: scenePhase) { newPhase in
                    switch newPhase {
                    case .active:
                        Task { await model.refreshOnForeground() }
                    case .background:
                        BackgroundRefresh.schedule()
                    default:
                        break
                    }
                }
        }
    }
}
