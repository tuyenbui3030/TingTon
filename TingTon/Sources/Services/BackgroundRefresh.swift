import Foundation
import BackgroundTasks

/// Opportunistic window refill via BGAppRefreshTask (iOS decides when it runs).
enum BackgroundRefresh {
    static let identifier = "com.tuyenbui3030.tington.refresh"

    private static var isDisabled: Bool {
        ProcessInfo.processInfo.arguments.contains("-UITesting")
    }

    /// Call from `application(_:didFinishLaunchingWithOptions:)`.
    static func register() {
        guard !isDisabled else { return }
        BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: nil) { task in
            handle(task)
        }
    }

    /// Call when the app goes to the background and after each refresh.
    static func schedule() {
        guard !isDisabled else { return }
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 6 * 60 * 60)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            NSLog("TingTon: could not schedule background refresh: %@", String(describing: error))
        }
    }

    private static func handle(_ task: BGTask) {
        schedule()
        let work = Task { @MainActor in
            await AppModel.shared.scheduler.rescheduleAll()
            task.setTaskCompleted(success: true)
        }
        task.expirationHandler = {
            work.cancel()
            task.setTaskCompleted(success: false)
        }
    }
}
