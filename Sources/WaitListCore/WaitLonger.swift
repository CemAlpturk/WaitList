import Foundation

/// Choices for "wait longer" on an item that has no verdict yet: a few quick presets, or any later day.
public enum WaitLonger {
    /// One-click choices, in days.
    public static let presetDays = [1, 3, 7, 14, 30]

    /// How far ahead a picked day can be, counted from the earliest day.
    public static let maxDaysAhead = 365

    /// "1 day", "3 days", "1 week", "2 weeks", "30 days".
    public static func label(days: Int) -> String {
        if days >= 7, days % 7 == 0, days <= 28 {
            let weeks = days / 7
            return weeks == 1 ? "1 week" : "\(weeks) weeks"
        }
        return days == 1 ? "1 day" : "\(days) days"
    }

    /// The first day the item can be pushed to: the day after the later of its decision time and `now`.
    /// Returned as the start of that day.
    public static func earliestDay(for item: Item, now: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: max(item.decideAt, now))
        return calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
    }

    /// The days a date picker should offer for `item`: from `earliestDay` to `maxDaysAhead` days after it.
    public static func dayRange(for item: Item, now: Date, calendar: Calendar = .current) -> ClosedRange<Date> {
        let earliest = earliestDay(for: item, now: now, calendar: calendar)
        let latest = calendar.date(byAdding: .day, value: maxDaysAhead, to: earliest)
            ?? earliest.addingTimeInterval(TimeInterval(maxDaysAhead) * 86_400)
        return earliest...latest
    }
}
