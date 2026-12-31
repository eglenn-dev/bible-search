import SwiftUI

// Design tokens, from the web app's theme (client/src/index.css): the
// Church's teal for links and actions, ink on white, a serif for scripture
// and talk text. New York (the system serif) stands in for Source Serif.

extension Color {
    /// #157493 light, #49b8dc dark (the asset's AccentColor).
    static let brand = Color("AccentColor")

    static let cardFill = Color(light: .init(white: 1, alpha: 0.86), dark: .init(red: 38 / 255, green: 40 / 255, blue: 43 / 255, alpha: 0.86))
    static let cardStroke = Color(light: .init(red: 224 / 255, green: 226 / 255, blue: 226 / 255, alpha: 0.75), dark: .init(white: 1, alpha: 0.1))
    /// Text and icons on a brand-filled button: white on the dark teal,
    /// ink on the light teal of dark mode (as the web's --primary-foreground).
    static let onBrand = Color(light: .white, dark: .init(red: 23 / 255, green: 24 / 255, blue: 26 / 255, alpha: 1))
    /// The flat background behind every screen, as the web's --background.
    static let pageBackground = Color(light: .white, dark: .init(red: 23 / 255, green: 24 / 255, blue: 26 / 255, alpha: 1))
    /// Settings rows: the system's fill is nearly the page's own colour.
    static let formRow = Color(light: .init(red: 243 / 255, green: 245 / 255, blue: 245 / 255, alpha: 1), dark: .init(red: 38 / 255, green: 40 / 255, blue: 43 / 255, alpha: 1))
    static let destructiveText = Color(light: .init(red: 176 / 255, green: 5 / 255, blue: 4 / 255, alpha: 1), dark: .init(red: 252 / 255, green: 116 / 255, blue: 115 / 255, alpha: 1))

    init(light: UIColor, dark: UIColor) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

/// Passage and answer text: a serif that grows with the system text size
/// (`Font.system(size:)` alone never does).
private struct ReadingFont: ViewModifier {
    @ScaledMetric private var size: CGFloat

    init(size: CGFloat) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, design: .serif).leading(.loose))
    }
}

extension View {
    func readingFont(_ size: CGFloat) -> some View { modifier(ReadingFont(size: size)) }
}

extension Font {
    static func display(_ style: Font.TextStyle, weight: Font.Weight = .semibold) -> Font {
        .system(style, design: .serif, weight: weight)
    }
}

/// Content cards. Glass is for controls; reading surfaces stay solid.
struct CardBackground: ViewModifier {
    var selected = false
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .background(Color.cardFill, in: .rect(cornerRadius: radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(selected ? Color.brand.opacity(0.7) : Color.cardStroke, lineWidth: selected ? 1.5 : 0.75)
            }
            .shadow(color: Color(red: 16 / 255, green: 60 / 255, blue: 78 / 255).opacity(0.06), radius: 3, y: 1)
    }
}

extension View {
    func card(selected: Bool = false, radius: CGFloat = 22) -> some View {
        modifier(CardBackground(selected: selected, radius: radius))
    }
}

/// "Recent searches" / "Sources" section heading with an optional action.
struct SectionHeader<Trailing: View>: View {
    var title: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            trailing
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 2)
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(title: String) {
        self.title = title
        self.trailing = EmptyView()
    }
}

/// A notice card: icon, bold lead-in, explanation.
struct NoticeCard<Footer: View>: View {
    var symbol: String
    var title: String
    var message: String
    @ViewBuilder var footer: Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: symbol)
                    .foregroundStyle(Color.brand)
                    .font(.body.weight(.semibold))
                    .frame(width: 22)
                Text("\(Text(title).fontWeight(.semibold).foregroundStyle(.primary)) \(Text(message).foregroundStyle(.secondary))")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            footer
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

extension NoticeCard where Footer == EmptyView {
    init(symbol: String, title: String, message: String) {
        self.init(symbol: symbol, title: title, message: message) { EmptyView() }
    }
}

/// A small numbered badge (Ask citations).
struct CitationBadge: View {
    var number: Int
    var filled = false

    var body: some View {
        Text("\(number)")
            .font(.caption2.weight(.bold))
            .monospacedDigit()
            .foregroundStyle(filled ? Color.onBrand : Color.brand)
            .padding(.horizontal, 5)
            .frame(minWidth: 18, minHeight: 18)
            .background(filled ? Color.brand : Color.brand.opacity(0.14), in: .capsule)
    }
}

/// Reading width for a column of cards on wide screens.
let readingWidth: CGFloat = 700

/// The tab bar is at the bottom: every iPhone, and narrow iPad windows.
@MainActor func tabsAtBottom(_ sizeClass: UserInterfaceSizeClass?) -> Bool {
    UIDevice.current.userInterfaceIdiom == .phone || sizeClass == .compact
}

/// Extra room under the floating tab bar, which iOS sets close to the bottom
/// of the screen.
let tabBarLift: CGFloat = 8

extension View {
    /// On a tab's content: raises the system tab bar by `lift`. SwiftUI can't
    /// move it (safe area padding on the `TabView` does nothing), but its
    /// controller keeps the bar inside any additional safe area.
    func tabBarLifted(by lift: CGFloat) -> some View {
        background { TabBarLifter(lift: lift).accessibilityHidden(true) }
    }
}

private struct TabBarLifter: UIViewControllerRepresentable {
    var lift: CGFloat

    func makeUIViewController(context: Context) -> Controller { Controller() }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.lift = lift
        controller.apply()
    }

    final class Controller: UIViewController {
        var lift: CGFloat = 0

        override func viewDidLoad() {
            super.viewDidLoad()
            view.isUserInteractionEnabled = false
        }

        // Not in the tab bar controller yet on the first update.
        override func viewIsAppearing(_ animated: Bool) {
            super.viewIsAppearing(animated)
            apply()
        }

        func apply() {
            guard let tabs = tabBarController else { return }
            // The tab too, or its last line scrolls that much closer to the bar.
            let content = sequence(first: self as UIViewController, next: \.parent).first { $0.parent === tabs }
            for controller in [tabs, content].compactMap(\.self)
            where controller.additionalSafeAreaInsets.bottom != lift {
                controller.additionalSafeAreaInsets.bottom = lift
            }
        }
    }
}

/// A tab's large title. With the tabs at the bottom, a plain large title
/// leaves an empty bar above it, so the title goes in the bar and the subtitle
/// just under it (in the bar too, it would shrink the title). With the tabs at
/// the top there's no such row, and the title sits below them.
private struct TabTitle: ViewModifier {
    let title: String
    let subtitle: String?
    /// Tabs at the top only: tuck the title away.
    let small: Bool
    @Environment(\.horizontalSizeClass) private var width
    @Environment(\.verticalSizeClass) private var height

    func body(content: Content) -> some View {
        let inBar = tabsAtBottom(width)
        content
            .safeAreaBar(edge: .top, spacing: 0) {
                // A phone on its side has no height to spare.
                if inBar, height != .compact, let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        // It stays put while you scroll: keep it to one line,
                        // growing about as little as the bar's title does.
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                }
            }
            .navigationTitle(title)
            .navigationSubtitle(inBar ? "" : subtitle ?? "")
            .toolbarTitleDisplayMode(inBar ? .inlineLarge : small ? .inline : .large)
    }
}

extension View {
    func tabTitle(_ title: String, subtitle: String? = nil, small: Bool = false) -> some View {
        modifier(TabTitle(title: title, subtitle: subtitle, small: small))
    }
}
