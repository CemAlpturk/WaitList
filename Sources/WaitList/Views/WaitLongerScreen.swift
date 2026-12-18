import SwiftUI
import WaitListCore

/// "Wait longer" with a day of the user's choosing: quick presets plus a calendar.
struct WaitLongerScreen: View {
    let item: Item

    @Environment(ItemStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(Router.self) private var router

    @State private var day: Date?

    private var range: ClosedRange<Date> {
        WaitLonger.dayRange(for: item, now: store.now, calendar: store.calendar)
    }

    /// The picked day, or by default a week after the earliest choice's start (the old fixed "wait longer").
    private var selectedDay: Date {
        if let day { return day }
        return preset(NotificationPlan.extendDays) ?? range.lowerBound
    }

    private var dayBinding: Binding<Date> {
        Binding(get: { selectedDay }, set: { day = $0 })
    }

    /// The decision time on the picked day.
    private var decideDate: Date {
        Scheduling.retimed(selectedDay, to: settings.notificationTime, calendar: store.calendar)
    }

    /// The day `days` days after the later of the decision time and now, like the menu presets.
    private func preset(_ days: Int) -> Date? {
        let date = Scheduling.decideDate(from: max(item.decideAt, store.now), waitDays: days,
                                         time: settings.notificationTime, calendar: store.calendar)
        let start = store.calendar.startOfDay(for: date)
        return range.contains(start) ? start : nil
    }

    private func isPreset(_ days: Int) -> Bool {
        preset(days).map { store.calendar.isDate($0, inSameDayAs: selectedDay) } ?? false
    }

    private var daysFromToday: Int {
        let today = store.calendar.startOfDay(for: store.now)
        return store.calendar.dateComponents([.day], from: today, to: store.calendar.startOfDay(for: selectedDay))
            .day ?? 0
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Wait Longer")
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.name)
                            .font(.body.weight(.semibold))
                            .lineLimit(2)
                        Text(Format.waited(item, now: store.now, calendar: store.calendar))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    FormField(label: "Wait") {
                        HStack(spacing: 6) {
                            ForEach(WaitLonger.presetDays, id: \.self) { days in
                                Button(WaitLonger.label(days: days)) {
                                    if let date = preset(days) { day = date }
                                }
                                .modifier(PresetButtonStyle(isSelected: isPreset(days)))
                                .controlSize(.small)
                                .disabled(preset(days) == nil)
                            }
                        }
                    }

                    FormField(label: "Or pick a day") {
                        DatePicker("Day", selection: dayBinding, in: range, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .labelsHidden()
                            .frame(maxWidth: .infinity, alignment: .center)
                    }

                    Label {
                        Text("You'll decide on \(Format.shortDate(decideDate)) at \(Format.time(decideDate))"
                             + " (in \(Format.days(daysFromToday)))")
                    } icon: {
                        Image(systemName: "calendar")
                    }
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }
                .padding(16)
            }
            Divider()
            HStack(spacing: 8) {
                Spacer()
                Button("Cancel") { router.show(.list) }
                    .keyboardShortcut(.cancelAction)
                    .help("Cancel (Esc)")
                Button("Wait Until \(Format.shortDate(decideDate))", action: save)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }

    private func save() {
        withAnimation(.snappy) { store.extend(item.id, until: selectedDay) }
        router.show(.list)
    }
}

/// Fills the chosen preset with the accent color; the others stay plain bordered buttons.
private struct PresetButtonStyle: ViewModifier {
    let isSelected: Bool

    func body(content: Content) -> some View {
        if isSelected {
            content.buttonStyle(.borderedProminent)
        } else {
            content.buttonStyle(.bordered)
        }
    }
}
