import SwiftUI

/// docs/09 screen principle 5 ("title + one-line description + at most 2 buttons"), drawn the way
/// the rest of the app is drawn: a square-cornered node on the grid, not the platform's own alert.
/// `alert` and `confirmationDialog` are containers with their own shape, their own material and
/// their own corner radius, and none of those is in docs/09 — so this is the surface, a
/// [Blueprint.line] border and the [Radius.node] corner, with no shadow.
///
/// The Android shell's `BlueprintDialog` is the same component, and this mirrors it line for line:
/// the body scrolls on its own so a long one (the disconnect warnings) never pushes the answers off
/// the screen, and the answers stack when a row of them no longer fits (docs/09 Fluid typography).
///
/// There is no motion to reduce: nothing here animates.
public struct BlueprintDialog<Actions: View, Content: View>: View {
    @Environment(\.blueprint) private var blueprint
    @Environment(\.blueprintDialogOnSheet) private var onSheet
    private let title: String
    private let actions: Actions
    private let content: Content

    public init(
        title: String,
        @ViewBuilder actions: () -> Actions,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.actions = actions()
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            // docs/09 "Component measurements" — Dialog: a title of 20, and it is the heading of what is up.
            Text(verbatim: title)
                .font(blueprint.fonts.title)
                .foregroundStyle(blueprint.palette.text)
                .accessibilityAddTraits(.isHeader)
                // docs/09 Fluid typography: three lines is what the header may take. Every title here is
                // a short question; the one thing that can outgrow it is the user's own recording
                // name inside "Delete ‘…’?", and cutting *that* in the middle is what keeps the
                // question itself — its first words and its question mark — readable.
                .lineLimit(Self.titleLines)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)
            // The card is as tall as its question and no taller: a two-line dialog is a two-line
            // card. What scrolls when the body outgrows the screen is the page it sits on
            // ([BlueprintDialogSheet], the iPhone's bottom sheet), not a region inside it — a scroll
            // view here would claim every point the sheet offered and leave the card stretched to the
            // bottom of it.
            VStack(alignment: .leading, spacing: Space.s) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // docs/09 "Accessibility" · Fluid typography: the answers go across while they fit
            // and downwards when they do not — an answer clipped to a syllable makes the question
            // unanswerable. Stacked they go full width and keep their order, which puts the primary
            // one at the bottom: last, as it is last on the right, and nearest the thumb (docs/09
            // screen principle 8).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s) {
                    Spacer(minLength: 0)
                    actions
                }
                VStack(spacing: Space.s) {
                    actions
                }
                .environment(\.blueprintButtonFillsWidth, true)
            }
        }
        .padding(Space.m)
        // On a sheet the sheet's width is the dialog's: a 420 inside the Mac's 460 left the words 36 from its edge and 16
        // from its top.
        .frame(maxWidth: onSheet ? .infinity : Self.maxWidth)
        // On a sheet of its own the sheet is the card — its edge, its corners — and a second card inside it was a frame
        // in a frame (2026-10-28). Over a scrim the card is the only edge there is.
        .background(onSheet ? Color.clear : blueprint.palette.surface, in: RoundedRectangle(cornerRadius: Radius.node))
        .overlay {
            // …and a card edge in `inputBorder`: the grid's colour is decoration (2026-10-15).
            if !onSheet {
                RoundedRectangle(cornerRadius: Radius.node)
                    .strokeBorder(blueprint.palette.inputBorder, lineWidth: blueprint.line)
            }
        }
    }

    /// How much of a long question stays in the header.
    static var titleLines: Int { 3 }

    /// Wide enough for the disconnect warnings, narrow enough that a dialog on a Mac window still
    /// reads as something sitting *on* the screen rather than as another screen.
    static var maxWidth: CGFloat { 420 }
}

extension View {
    /// The dialog as the platform presents a modal: a sheet of the dot grid with the dialog drawn
    /// on it, the sheet's edge its card's. The one presentation both shells use for a question that
    /// has to be answered before anything else happens — on the iPhone the bottom sheet the title is
    /// asked on ([blueprintBottomSheet]), which only its answers close.
    ///
    /// - Parameter onDismiss: the iPhone's tap outside it, for a question one of whose answers is to leave it for later
    ///   (docs/08 "Organizing"); the Mac's sheet has Esc on that answer's button instead.
    public func blueprintDialog<Content: View>(
        isPresented: Binding<Bool>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        #if os(iOS)
        blueprintBottomSheet(isPresented: isPresented.wrappedValue, onDismiss: onDismiss) {
            content().environment(\.blueprintDialogOnSheet, true)
        }
        #else
        sheet(isPresented: isPresented) {
            BlueprintDialogSheet { content() }
        }
        #endif
    }

    /// The same, driven by the thing the dialog is about — which is also what carries the counts it
    /// has to say (how many parts, how many recordings).
    public func blueprintDialog<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        #if os(iOS)
        blueprintBottomSheet(item: item.wrappedValue) { value in
            content(value).environment(\.blueprintDialogOnSheet, true)
        }
        #else
        sheet(item: item) { value in
            BlueprintDialogSheet { content(value) }
        }
        #endif
    }
}

extension View {
    /// The dialog drawn *in* the screen rather than presented over it: a scrim across what the
    /// question is about, and the card on top of it.
    ///
    /// For the two places a sheet cannot go. A view may host one sheet, and a screen that already
    /// has one — the record screen's naming prompt, which is a different question with a different
    /// answer — has no second one to give. And a `LSUIElement` menu-bar app has no window at all:
    /// its popover *is* the surface, so its dialogs are drawn inside it.
    ///
    /// - Parameter scrolls: false for a card that scrolls its own body under a header that stays (the Mac's Ask,
    ///   2026-10-10): it is then handed the height there is rather than an endless one.
    /// - Parameter onDismiss: a tap outside the card, for a question that can be left for later ([BlueprintDialogScrim]).
    public func blueprintDialogOverlay<Content: View>(
        isPresented: Binding<Bool>,
        scrolls: Bool = true,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        overlay {
            if isPresented.wrappedValue {
                BlueprintDialogScrim(scrolls: scrolls, onDismiss: onDismiss) { content() }
            }
        }
    }
}

/// The dark behind a dialog drawn inside a screen: it dims what the question is about without
/// hiding it, and swallows the taps that would otherwise reach what is underneath — or, given [onDismiss], takes a
/// tap outside the card as leaving the question for later (docs/08 "Organizing").
///
/// docs/09 trend 7 keeps material for chrome, so this is a flat wash of the page colour rather than
/// a blur — there is nothing here for glass to be the chrome of.
public struct BlueprintDialogScrim<Content: View>: View {
    @Environment(\.blueprint) private var blueprint
    private let scrolls: Bool
    private let onDismiss: (() -> Void)?
    private let content: Content

    public init(scrolls: Bool = true, onDismiss: (() -> Void)? = nil, @ViewBuilder content: () -> Content) {
        self.scrolls = scrolls
        self.onDismiss = onDismiss
        self.content = content()
    }

    public var body: some View {
        Group {
            if let onDismiss {
                scrim { content.contentShape(Rectangle()).onTapGesture {} }
                    .onTapGesture(perform: onDismiss)
                    .accessibilityAction(.escape, onDismiss)
            } else {
                scrim { content }
            }
        }
        // The scrim is the dialog: a screen reader that could still reach the list behind it would
        // be reading a screen the question has taken over.
        .accessibilityAddTraits(.isModal)
    }

    /// The wash and [card] on it. Given [onDismiss], the card swallows its own taps, which are not taps outside it.
    private func scrim<Card: View>(@ViewBuilder card: () -> Card) -> some View {
        ZStack {
            blueprint.palette.background.opacity(0.86)
            if scrolls {
                ScrollView {
                    card().padding(Space.m).frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
            } else {
                card().padding(Space.m).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .contentShape(Rectangle())
    }
}

private struct DialogOnSheetKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// The dialog is the whole of a sheet ([BlueprintDialogSheet], the iPhone's bottom sheet), which draws its edge for it.
    var blueprintDialogOnSheet: Bool {
        get { self[DialogOnSheetKey.self] }
        set { self[DialogOnSheetKey.self] = newValue }
    }
}

#if !os(iOS)
/// The sheet a [BlueprintDialog] is presented on off the iPhone: the dot grid, with the dialog drawn straight onto it, the sheet's
/// own edge being the card's — as the iPhone's bottom sheet is ([blueprintBottomSheet]).
public struct BlueprintDialogSheet<Content: View>: View {
    private let content: Content
    /// The card's height with its margin. The sheet is that tall, so a two-line question is not
    /// left above an empty band of grid; a list taller than the window scrolls.
    @State private var height: CGFloat?

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        ScrollView {
            content
                .environment(\.blueprintDialogOnSheet, true)
                .frame(maxWidth: .infinity)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .dotGridBackground()
        // As tall as the question, as on the iPhone: with no card to hold them, the answers would otherwise sit above
        // an empty band of a fixed 300. A fixed width, so a long body wraps rather than widening the sheet.
        .frame(width: 460)
        .frame(minHeight: height ?? 300)
    }
}
#endif

/// docs/09: the body is 14, the app's running text, whatever it says (2026-10-28); what it means decides the colour
/// and nothing else.
public enum DialogTone: Sendable {
    case body
    case muted
    /// Something to wait out or put right first — not a failure (2026-10-10, 2.10).
    case warning
    case danger
}

/// One line of a dialog body.
public struct BlueprintDialogText: View {
    @Environment(\.blueprint) private var blueprint
    private let text: String
    private let tone: DialogTone

    public init(_ text: String, tone: DialogTone = .body) {
        self.text = text
        self.tone = tone
    }

    public var body: some View {
        Text(verbatim: text)
            .font(blueprint.fonts.bodySmall)
            .foregroundStyle(ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var ink: Color {
        switch tone {
        case .body: return blueprint.palette.text
        case .muted: return blueprint.palette.textMuted
        case .warning: return BadgeTone.warning.ink(blueprint.palette)
        case .danger: return blueprint.palette.danger
        }
    }
}

/// One of several answers, as one accessibility element: what VoiceOver reads is
/// "<label>, selected" and not an unnamed mark beside a label it cannot see (docs/09 "Accessibility"). The
/// row is [minTouch] tall whatever the label does.
public struct BlueprintRadioRow: View {
    private let label: String
    private let selected: Bool
    private let action: () -> Void

    public init(_ label: String, selected: Bool, action: @escaping () -> Void) {
        self.label = label
        self.selected = selected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            OptionRow(label: label, selected: selected, filled: false)
        }
        .buttonStyle(.plain)
        .pointerCursor()
        .focusEffectDisabled()
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}

/// The same row for an answer that is on or off rather than one of a set — announced as the switch
/// it is through `accessibilityRepresentation`, the way [BlueprintSwitchStyle] is.
public struct BlueprintCheckRow: View {
    private let label: String
    @Binding private var isOn: Bool

    public init(_ label: String, isOn: Binding<Bool>) {
        self.label = label
        _isOn = isOn
    }

    public var body: some View {
        Button { isOn.toggle() } label: {
            OptionRow(label: label, selected: isOn, filled: true)
        }
        .buttonStyle(.plain)
        .pointerCursor()
        .focusEffectDisabled()
        .accessibilityRepresentation {
            Toggle(isOn: $isOn) { Text(verbatim: label) }
        }
    }
}

private struct OptionRow: View {
    @Environment(\.blueprint) private var blueprint
    /// docs/09 "Disabled, focus and structure": an answer that cannot be changed now draws in `disabled`.
    @Environment(\.isEnabled) private var isEnabled
    let label: String
    let selected: Bool
    let filled: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            SelectionMark(selected: selected, filled: filled)
                // The mark sits on the first line of a label that wrapped, not in the middle of it.
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3 }
            Text(verbatim: label)
                .font(blueprint.fonts.bodySmall)
                .foregroundStyle(isEnabled ? blueprint.palette.text : blueprint.palette.disabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Space.s)
        .frame(minHeight: minTouch)
        .contentShape(Rectangle())
        .blueprintFocusRing(radius: 0)
    }
}

/// docs/09 "Shape": no circles and no pills, so both marks are squares on the badge radius. A radio
/// holds a smaller square inside its outline; a checkbox fills, because "on" is a state and "this
/// one of the two" is a position.
///
/// The outline is on [BlueprintPalette.line] — the token the hairline and every bordered node take
/// — so high contrast thickens it here too (docs/09 "High-contrast mode"). An unchecked box is nothing
/// *but* its outline, which is what made it the one that needed it.
///
/// Disabled, it keeps what it shows — ticked or not — in `disabled`, its edge dashed (docs/09 "Disabled, focus and
/// structure").
private struct SelectionMark: View {
    @Environment(\.blueprint) private var blueprint
    @Environment(\.isEnabled) private var isEnabled
    let selected: Bool
    let filled: Bool

    var body: some View {
        let ink = !isEnabled ? blueprint.palette.disabled : selected ? blueprint.palette.accent : blueprint.palette.textMuted
        RoundedRectangle(cornerRadius: Radius.badge)
            .fill(selected && filled ? ink : .clear)
            .overlay {
                if selected {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(filled ? blueprint.palette.onAccent : ink)
                        .frame(width: 8, height: 8)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: Radius.badge)
                    .strokeBorder(ink, style: StrokeStyle(lineWidth: blueprint.line, dash: isEnabled ? [] : BlueprintButton.dash))
            }
            .frame(width: 18, height: 18)
    }
}

/// A link inside a dialog — the Google permissions page, the consent guidance. Accent *and*
/// underlined, because a link that is only a colour is invisible to a colour-blind reader (docs/09
/// "Every state is color + text"), and [minTouch] tall because it is something you tap.
public struct BlueprintDialogLink: View {
    @Environment(\.blueprint) private var blueprint
    private let label: String
    private let action: () -> Void

    public init(_ label: String, action: @escaping () -> Void) {
        self.label = label
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(verbatim: label)
                .font(blueprint.fonts.bodySmall)
                .foregroundStyle(blueprint.palette.accent)
                .underline()
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: minTouch, alignment: .leading)
                .contentShape(Rectangle())
                .blueprintFocusRing(radius: 0)
        }
        .buttonStyle(.plain)
        .pointerCursor()
        .focusEffectDisabled()
    }
}
