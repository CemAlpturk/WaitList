import SwiftUI
import WaitListCore

/// What a row can ask the list to do. The list owns confirmations and the undo toast.
struct ItemActions {
    var decide: (Item, Outcome) -> Void
    /// "Wait longer" by a number of days.
    var extend: (Item, Int) -> Void
    /// "Wait longer" until a day the user picks: opens the date picker.
    var pickWaitDate: (Item) -> Void
    /// "Want it": approve without buying yet.
    var approve: (Item) -> Void
    /// Takes back an approval.
    var unapprove: (Item) -> Void
    var edit: (Item) -> Void
    /// Asks for confirmation first.
    var delete: (Item) -> Void
    var undo: (Item) -> Void
}

extension Item {
    /// Tooltip for a row: the full name, then the note when there is one.
    var tooltip: String {
        [name, note].compactMap { $0 }.joined(separator: "\n")
    }
}

/// The "wait longer" choices: a few presets, then "Pick a Date…". Shared by the row menus and the due row.
struct WaitLongerMenuItems: View {
    let item: Item
    let actions: ItemActions

    var body: some View {
        ForEach(WaitLonger.presetDays, id: \.self) { days in
            // Title case for menus: "1 Day", "2 Weeks".
            Button(WaitLonger.label(days: days).capitalized) { actions.extend(item, days) }
        }
        Divider()
        Button("Pick a Date…") { actions.pickWaitDate(item) }
    }
}

/// Menu items for an undecided item, shared by the `⋯` menu and the context menu.
struct UndecidedItemMenu: View {
    let item: Item
    let actions: ItemActions
    var includesDecide = true

    var body: some View {
        if includesDecide {
            Menu("Decide Now") {
                // Same wording as the notification buttons.
                Button("Skip it") { actions.decide(item, .skipped) }
                Button("Want it") { actions.approve(item) }
                Button("Bought it") { actions.decide(item, .bought) }
            }
        }
        Menu("Wait Longer") {
            WaitLongerMenuItems(item: item, actions: actions)
        }
        Divider()
        Button("Edit…") { actions.edit(item) }
        Button("Delete…", role: .destructive) { actions.delete(item) }
    }
}

/// Menu items for an approved item, shared by the `⋯` menu and the context menu.
struct ApprovedItemMenu: View {
    let item: Item
    let actions: ItemActions

    var body: some View {
        Button("Bought it") { actions.decide(item, .bought) }
        Button("Changed my mind") { actions.decide(item, .skipped) }
        Button("Undo Approval") { actions.unapprove(item) }
        Divider()
        Button("Edit…") { actions.edit(item) }
        Button("Delete…", role: .destructive) { actions.delete(item) }
    }
}

/// Menu items for a decided item, shared by the `⋯` menu and the context menu.
struct DecidedItemMenu: View {
    let item: Item
    let actions: ItemActions

    var body: some View {
        Button("Undo Decision") { actions.undo(item) }
        Divider()
        Button("Delete…", role: .destructive) { actions.delete(item) }
    }
}

// MARK: Ready to decide

/// A due item: what it is, how long it waited, the three decision buttons and a quiet "wait longer".
struct DueRow: View {
    let item: Item
    let actions: ItemActions
    @Environment(ItemStore.self) private var store
    @Environment(AppSettings.self) private var settings

    /// The note, when it is plain text (a link gets the link icon instead).
    private var plainNote: String? {
        guard item.noteURL == nil, let note = item.note, !note.isEmpty else { return nil }
        return note
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 6) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(item.name)
                            .font(.body.weight(.semibold))
                            .lineLimit(2)
                            .help(item.tooltip)
                        if let url = item.noteURL {
                            LinkButton(url: url)
                        }
                    }
                    HStack(spacing: 0) {
                        if let price = item.price {
                            Text(Format.price(price, currencyCode: settings.currencyCode))
                                .foregroundStyle(.secondary)
                            Text("  ·  ").foregroundStyle(.tertiary)
                        }
                        Text(Format.waited(item, now: store.now, calendar: store.calendar))
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    .lineLimit(1)
                    if let plainNote {
                        Text(plainNote)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .italic()
                            .lineLimit(2)
                            .help(plainNote)
                    }
                }
                Spacer(minLength: 4)
                MoreMenu(itemName: item.name) {
                    UndecidedItemMenu(item: item, actions: actions, includesDecide: false)
                }
            }
            VStack(spacing: 4) {
                HStack(spacing: 8) {
                    Button {
                        actions.decide(item, .skipped)
                    } label: {
                        Text("Skip it").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.saved)
                    .help("You don't need it. Its price goes to your history as money saved.")
                    .accessibilityLabel("Skip \(item.name)")

                    Button {
                        actions.approve(item)
                    } label: {
                        Text("Want it").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .help("You still want it but haven't bought it yet. It moves to Approved.")
                    .accessibilityLabel("Want \(item.name)")

                    Button {
                        actions.decide(item, .bought)
                    } label: {
                        Text("Bought it").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .help("You still wanted it and bought it.")
                    .accessibilityLabel("Bought \(item.name)")
                }
                Menu {
                    WaitLongerMenuItems(item: item, actions: actions)
                } label: {
                    HStack(spacing: 4) {
                        Text("Not sure? Wait longer")
                        Image(systemName: "chevron.down")
                            .imageScale(.small)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .contentShape(Rectangle())
                }
                // Borderless menus draw their label in the primary color; plain keeps the grey but
                // has no indicator, hence the chevron above.
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                .frame(maxWidth: .infinity)
                .help("Decide again later: pick how long to wait, or a day.")
                .accessibilityLabel("Wait longer for \(item.name)")
            }
        }
        .padding(10)
        .card(tint: Color(nsColor: .systemGreen), tintOpacity: 0.10)
        .contextMenu {
            UndecidedItemMenu(item: item, actions: actions)
        }
    }
}

// MARK: Waiting

/// A waiting item: name, price, time left and a thin progress bar.
struct WaitingRow: View {
    let item: Item
    let actions: ItemActions
    @Environment(ItemStore.self) private var store
    @Environment(AppSettings.self) private var settings

    /// Days waited / (waited + left), so the bar fills up as the decision gets closer.
    private var progress: Double {
        let waited = item.daysWaited(at: store.now, calendar: store.calendar)
        let left = item.daysLeft(at: store.now, calendar: store.calendar)
        let total = waited + left
        return total == 0 ? 1 : Double(waited) / Double(total)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(item.name)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .help(item.tooltip)
                if let url = item.noteURL {
                    LinkButton(url: url)
                }
                Spacer(minLength: 6)
                if let price = item.price {
                    Text(Format.price(price, currencyCode: settings.currencyCode))
                        .font(.callout)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .fixedSize()
                }
                MoreMenu(itemName: item.name) {
                    UndecidedItemMenu(item: item, actions: actions)
                }
            }
            HStack(spacing: 10) {
                Text(Format.timeLeft(item, now: store.now, calendar: store.calendar))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                WaitProgressBar(value: progress)
                    .frame(width: 56)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .contextMenu {
            UndecidedItemMenu(item: item, actions: actions)
        }
    }
}

// MARK: Approved

/// An approved item: name, price, how long ago it was approved and a small "Bought it" button.
struct ApprovedRow: View {
    let item: Item
    let actions: ItemActions
    @Environment(ItemStore.self) private var store
    @Environment(AppSettings.self) private var settings

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(item.name)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .help(item.tooltip)
                if let url = item.noteURL {
                    LinkButton(url: url)
                }
                Spacer(minLength: 6)
                if let price = item.price {
                    Text(Format.price(price, currencyCode: settings.currencyCode))
                        .font(.callout)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .fixedSize()
                }
                MoreMenu(itemName: item.name) {
                    ApprovedItemMenu(item: item, actions: actions)
                }
            }
            HStack(spacing: 10) {
                Text(Format.approved(item, now: store.now, calendar: store.calendar))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Button("Bought it") { actions.decide(item, .bought) }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("You bought it.")
                    .accessibilityLabel("Bought \(item.name)")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .contextMenu {
            ApprovedItemMenu(item: item, actions: actions)
        }
    }
}

// MARK: History

/// A decided item with its outcome.
struct HistoryRow: View {
    let item: Item
    let actions: ItemActions
    @Environment(ItemStore.self) private var store
    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(item.name)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .help(item.tooltip)
                    if let url = item.noteURL {
                        LinkButton(url: url)
                    }
                }
                if let decidedAt = item.decidedAt {
                    Text(Format.day(decidedAt, now: store.now, calendar: store.calendar))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 6)
            if let price = item.price {
                Text(Format.price(price, currencyCode: settings.currencyCode))
                    .font(.callout)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
            }
            if let outcome = item.outcome {
                OutcomeBadge(outcome: outcome)
            }
            MoreMenu(itemName: item.name) {
                DecidedItemMenu(item: item, actions: actions)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .contentShape(Rectangle())
        .contextMenu {
            DecidedItemMenu(item: item, actions: actions)
        }
    }
}
