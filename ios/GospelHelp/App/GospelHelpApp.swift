import SwiftUI

@main
struct GospelHelpApp: App {
    // Shared by every window: what's saved, recent searches, Ask's answers
    // and how many questions are left, the service's health and the speaker list.
    @State private var bookmarks = BookmarkStore()
    @State private var recents = RecentSearchStore()
    @State private var askHistory = AskHistoryStore()
    @State private var askAllowance = AskAllowance()
    @State private var backend = BackendMonitor()
    @State private var speakers = SpeakerStore()

    init() { AskConsent.resetIfNeeded() }

    var body: some Scene {
        WindowGroup {
            WindowRoot()
                .environment(bookmarks)
                .environment(recents)
                .environment(askHistory)
                .environment(askAllowance)
                .environment(backend)
                .environment(speakers)
                .environment(NetworkMonitor.shared)
                .onAppear { backend.start() }
        }
    }
}

/// One window's state: its tab, search, answer and open passage. iPad can
/// show several windows side by side, each its own.
struct WindowRoot: View {
    @Environment(RecentSearchStore.self) private var recents
    @Environment(AskHistoryStore.self) private var askHistory
    @Environment(AskAllowance.self) private var askAllowance
    @State private var router = AppRouter()
    @State private var search = SearchModel()
    @State private var ask = AskModel()
    @AppStorage("gs-theme") private var appearance: Appearance = .system
    @AppStorage(AskConsent.key) private var askConsented = false

    var body: some View {
        RootView()
            .environment(router)
            .environment(search)
            .environment(ask)
            .tint(.brand)
            .preferredColorScheme(appearance.colorScheme)
            .onAppear {
                search.attach(recents: recents)
                ask.attach(history: askHistory, allowance: askAllowance)
            }
            // An answer in progress keeps sending passages to the AI, so
            // withdrawing permission has to end it.
            .onChange(of: askConsented) { _, allowed in
                if !allowed, ask.running { ask.stop() }
            }
            .onOpenURL { url in
                router.incoming = ShareCodec.parse(url)
            }
    }
}
