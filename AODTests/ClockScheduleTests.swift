import XCTest
@testable import AOD

final class ClockScheduleTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testDefaultWindowsIncludeStartAndExcludeEnd() {
        let windows = [
            ClockWindow(startMinute: 150, endMinute: 240),
            ClockWindow(startMinute: 330, endMinute: 420)
        ]

        XCTAssertFalse(ClockSchedule.isVisible(at: date(hour: 2, minute: 29), windows: windows, calendar: calendar))
        XCTAssertTrue(ClockSchedule.isVisible(at: date(hour: 2, minute: 30), windows: windows, calendar: calendar))
        XCTAssertTrue(ClockSchedule.isVisible(at: date(hour: 3, minute: 59), windows: windows, calendar: calendar))
        XCTAssertFalse(ClockSchedule.isVisible(at: date(hour: 4, minute: 0), windows: windows, calendar: calendar))
        XCTAssertTrue(ClockSchedule.isVisible(at: date(hour: 5, minute: 30), windows: windows, calendar: calendar))
        XCTAssertFalse(ClockSchedule.isVisible(at: date(hour: 7, minute: 0), windows: windows, calendar: calendar))
    }

    func testWindowCanCrossMidnight() {
        let window = ClockWindow(startMinute: 23 * 60, endMinute: 60)

        XCTAssertTrue(window.contains(23 * 60 + 30))
        XCTAssertTrue(window.contains(30))
        XCTAssertFalse(window.contains(60))
        XCTAssertFalse(window.contains(12 * 60))
    }

    func testEqualOrInvalidWindowDoesNotShowClock() {
        XCTAssertFalse(ClockWindow(startMinute: 90, endMinute: 90).contains(90))
        XCTAssertFalse(ClockWindow(startMinute: -1, endMinute: 90).contains(30))
    }

    private func date(hour: Int, minute: Int) -> Date {
        calendar.date(
            from: DateComponents(year: 2026, month: 1, day: 1, hour: hour, minute: minute)
        )!
    }
}
