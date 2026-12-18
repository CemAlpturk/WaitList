import XCTest
@testable import WaitListCore

final class WaitLongerTests: XCTestCase {
    private let calendar = TestDates.stockholm

    private func item(decideAt: Date) -> Item {
        Item(name: "Sofa", createdAt: TestDates.date(2026, 10, 1, 9, 0), decideAt: decideAt)
    }

    func testPresetsAreSortedAndIncludeTheOldWeek() {
        XCTAssertEqual(WaitLonger.presetDays, WaitLonger.presetDays.sorted())
        XCTAssertTrue(WaitLonger.presetDays.contains(NotificationPlan.extendDays))
        XCTAssertTrue(WaitLonger.presetDays.allSatisfy { Scheduling.waitDaysRange.contains($0) })
    }

    func testLabels() {
        XCTAssertEqual(WaitLonger.label(days: 1), "1 day")
        XCTAssertEqual(WaitLonger.label(days: 3), "3 days")
        XCTAssertEqual(WaitLonger.label(days: 7), "1 week")
        XCTAssertEqual(WaitLonger.label(days: 14), "2 weeks")
        XCTAssertEqual(WaitLonger.label(days: 28), "4 weeks")
        XCTAssertEqual(WaitLonger.label(days: 30), "30 days")
        XCTAssertEqual(WaitLonger.label(days: 35), "35 days")
    }

    func testEarliestDayForDueItemIsTomorrow() {
        let due = item(decideAt: TestDates.date(2026, 10, 17, 9, 0))
        let now = TestDates.date(2026, 10, 19, 23, 30)
        XCTAssertEqual(WaitLonger.earliestDay(for: due, now: now, calendar: calendar),
                       TestDates.date(2026, 10, 20, 0, 0))
    }

    func testEarliestDayForWaitingItemIsTheDayAfterItsDecision() {
        let waiting = item(decideAt: TestDates.date(2026, 10, 24, 9, 0))
        let now = TestDates.date(2026, 10, 19, 12, 0)
        XCTAssertEqual(WaitLonger.earliestDay(for: waiting, now: now, calendar: calendar),
                       TestDates.date(2026, 10, 25, 0, 0))
    }

    func testDayRangeSpansAYear() {
        let due = item(decideAt: TestDates.date(2026, 10, 17, 9, 0))
        let range = WaitLonger.dayRange(for: due, now: TestDates.date(2026, 10, 19, 12, 0), calendar: calendar)
        XCTAssertEqual(range.lowerBound, TestDates.date(2026, 10, 20, 0, 0))
        XCTAssertEqual(range.upperBound, TestDates.date(2027, 10, 20, 0, 0))
    }
}
