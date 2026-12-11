import XCTest
import UserNotifications
@testable import TingTon

final class SchedulerTests: XCTestCase {
    private let now = TestCal.monday(8)

    private struct Env {
        let center: MockNotificationCenterClient
        let reminders: ReminderStore
        let settings: SettingsStore
        let sounds: CustomSoundStore
        let scheduler: NotificationScheduler
    }

    private func makeEnv(horizonDays: Int = 14) -> Env {
        let center = MockNotificationCenterClient()
        let reminders = ReminderStore(fileURL: nil)
        let settings = SettingsStore(fileURL: nil)
        let sounds = CustomSoundStore(fileURL: nil, soundsDirectory: makeTempSoundsDirectory())
        let nowValue = now
        let scheduler = NotificationScheduler(
            center: center,
            reminderStore: reminders,
            settingsStore: settings,
            soundStore: sounds,
            calendar: nil,
            now: { nowValue },
            planner: NotificationPlanner(maxPending: 60, horizonDays: horizonDays, calendar: TestCal.calendar),
            voicePackProvider: { _ in makeTestVoicePack() })
        return Env(center: center, reminders: reminders, settings: settings, sounds: sounds, scheduler: scheduler)
    }

    private func daily(_ title: String = "Nước", hour: Int = 9, mode: NotificationMode = .voice,
                       category: VoiceCategory = .water) -> Reminder {
        Reminder(title: title, emoji: "💧", category: category, time: TimeOfDay(hour: hour, minute: 0),
                 recurrence: .daily, notificationMode: mode)
    }

    private func requests(of reminder: Reminder, in env: Env) -> [UNNotificationRequest] {
        env.center.requests.filter { $0.identifier.hasPrefix(reminder.id.uuidString) }
    }

    func testRescheduleAddsPlanItemsWithIdsAndSounds() async {
        let env = makeEnv(horizonDays: 2)
        let r = daily()
        env.reminders.add(r)
        await env.scheduler.rescheduleAll()

        let reqs = env.center.requests.sorted { $0.identifier < $1.identifier }
        XCTAssertEqual(reqs.count, 2)
        let expectedIDs = [TestCal.monday(9), TestCal.date(2026, 12, 8, 9)]
            .map { "\(r.id.uuidString)@\(Int($0.timeIntervalSince1970))" }.sorted()
        XCTAssertEqual(reqs.map { $0.identifier }, expectedIDs)

        for req in reqs {
            XCTAssertNotNil(req.content.sound)
            XCTAssertEqual(req.content.interruptionLevel, .active)
            XCTAssertEqual(req.content.categoryIdentifier, NotificationIDs.categoryReminder)
            XCTAssertEqual(req.content.threadIdentifier, r.id.uuidString)
            XCTAssertEqual(req.content.title, "💧 Nước")
            XCTAssertEqual(req.content.userInfo[NotificationIDs.userInfoReminderID] as? String, r.id.uuidString)
            XCTAssertEqual(req.content.userInfo[NotificationIDs.userInfoCategory] as? String, "water")
            XCTAssertNotNil(req.content.userInfo[NotificationIDs.userInfoLineID] as? String)
            let trigger = req.trigger as? UNCalendarNotificationTrigger
            XCTAssertNotNil(trigger)
            XCTAssertEqual(trigger?.repeats, false)
            XCTAssertEqual(trigger?.dateComponents.hour, 9)
            XCTAssertEqual(trigger?.dateComponents.minute, 0)
        }
    }

    func testStaleManagedIDsRemovedButSnoozeAndTestKept() async {
        let env = makeEnv(horizonDays: 1)
        env.reminders.add(daily())
        env.center.seed("stale-reminder@123")
        env.center.seed("snooze|\(UUID().uuidString)|123")
        env.center.seed("test|123")
        await env.scheduler.rescheduleAll()

        let ids = env.center.identifiers
        XCTAssertFalse(ids.contains("stale-reminder@123"))
        XCTAssertTrue(ids.contains { $0.hasPrefix("snooze|") })
        XCTAssertTrue(ids.contains { $0.hasPrefix("test|") })
        XCTAssertEqual(ids.filter { $0.contains("@") }.count, 1)
    }

    func testDisablingReminderRemovesItsRequests() async {
        let env = makeEnv(horizonDays: 3)
        let a = daily("A"), b = daily("B", hour: 10)
        env.reminders.add(contentsOf: [a, b])
        await env.scheduler.rescheduleAll()
        XCTAssertEqual(requests(of: a, in: env).count, 3)

        env.reminders.setEnabled(false, id: a.id)
        await env.scheduler.rescheduleAll()
        XCTAssertEqual(requests(of: a, in: env).count, 0)
        XCTAssertEqual(requests(of: b, in: env).count, 3)
    }

    func testCancelRemovesOnlyThatReminder() async {
        let env = makeEnv(horizonDays: 3)
        let a = daily("A"), b = daily("B", hour: 10)
        env.reminders.add(contentsOf: [a, b])
        await env.scheduler.rescheduleAll()

        env.scheduler.cancel(reminderID: a.id)
        let cleared = await eventually { self.requests(of: a, in: env).isEmpty }
        XCTAssertTrue(cleared)
        XCTAssertEqual(requests(of: b, in: env).count, 3)
    }

    func testAtMost60Requests() async {
        let env = makeEnv()
        for i in 0..<10 {
            env.reminders.add(Reminder(title: "Spam\(i)", emoji: "💧",
                                       time: TimeOfDay(hour: 9, minute: i),
                                       recurrence: .interval(minutes: 5, until: TimeOfDay(hour: 23, minute: 0), days: Set(Weekday.allCases))))
        }
        await env.scheduler.rescheduleAll()
        XCTAssertEqual(env.center.requests.count, 60)
    }

    func testQuietWindowGivesPassiveAndNoSound() async {
        let env = makeEnv(horizonDays: 1)
        env.settings.settings.quietWindows = [QuietWindow(start: TimeOfDay(hour: 8, minute: 30), end: TimeOfDay(hour: 10, minute: 0))]
        env.reminders.add(daily())
        await env.scheduler.rescheduleAll()

        let req = env.center.requests.first
        XCTAssertNotNil(req)
        XCTAssertEqual(req?.content.interruptionLevel, .passive)
        XCTAssertNil(req?.content.sound)
    }

    func testSilencedUntilGivesNoSound() async {
        let env = makeEnv(horizonDays: 1)
        env.settings.settings.silencedUntil = TestCal.monday(9, 30)
        env.reminders.add(daily())
        await env.scheduler.rescheduleAll()

        let req = env.center.requests.first
        XCTAssertNotNil(req)
        XCTAssertNil(req?.content.sound)
        XCTAssertEqual(req?.content.interruptionLevel, .active)
    }

    func testConcurrentReschedulesLeaveConsistentPlan() async {
        let env = makeEnv(horizonDays: 3)
        env.reminders.add(daily())
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<5 {
                group.addTask { await env.scheduler.rescheduleAll() }
            }
        }
        XCTAssertEqual(env.center.requests.count, 3)
    }

    func testSnoozeAndTestRequests() async {
        let env = makeEnv(horizonDays: 1)
        let r = daily()
        env.reminders.add(r)
        await env.scheduler.scheduleSnooze(reminderID: r.id, minutes: 10)
        await env.scheduler.scheduleTest()

        let ids = env.center.identifiers
        XCTAssertTrue(ids.contains { $0.hasPrefix("snooze|\(r.id.uuidString)|") })
        XCTAssertTrue(ids.contains { $0.hasPrefix("test|") })
        XCTAssertFalse(ids.contains { $0.contains("@") })

        // Snoozes survive a replan.
        await env.scheduler.rescheduleAll()
        XCTAssertTrue(env.center.identifiers.contains { $0.hasPrefix("snooze|") })
    }
}
