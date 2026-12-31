import SwiftUI

/// Widest a settings form gets on iPad.
private let formWidth: CGFloat = 760

struct SettingsTab: View {
    @Environment(BookmarkStore.self) private var bookmarks
    @Environment(RecentSearchStore.self) private var recents
    @Environment(AskHistoryStore.self) private var askHistory
    @Environment(AppRouter.self) private var router
    @AppStorage("gs-theme") private var appearance: Appearance = .system
    @AppStorage(AskConsent.key) private var askConsented = false
    @State private var confirmingClear = false
    @State private var confirmingClearAnswers = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Appearance", selection: $appearance) {
                        ForEach(Appearance.allCases) { option in
                            Label(option.label, systemImage: option.symbol).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                Section("Explore") {
                    NavigationLink {
                        StatsView()
                    } label: {
                        Label("The library, by the numbers", systemImage: "chart.bar.xaxis")
                    }
                    NavigationLink {
                        MCPView()
                    } label: {
                        Label("Use with AI agents", systemImage: "powerplug")
                    }
                    WebLink(title: "Gospel Help on the web", symbol: "safari", url: URL(string: AppConfig.webBase)!)
                }
                .listRowBackground(Color.formRow)

                if bookmarks.count > 0 || !recents.items.isEmpty || !askHistory.answers.isEmpty {
                    Section {
                        if bookmarks.count > 0 {
                            Button(role: .destructive) {
                                confirmingClear = true
                            } label: {
                                Label("Clear saved passages", systemImage: "trash")
                                    .foregroundStyle(Color.destructiveText)
                            }
                            .confirmationDialog(
                                "Remove all \(bookmarks.count) saved \(bookmarks.count == 1 ? "passage" : "passages")?",
                                isPresented: $confirmingClear, titleVisibility: .visible
                            ) {
                                Button("Remove All", role: .destructive, action: clearSaved)
                            } message: {
                                Text("You can undo this right after.")
                            }
                        }
                        if !askHistory.answers.isEmpty {
                            Button(role: .destructive) {
                                confirmingClearAnswers = true
                            } label: {
                                Label("Clear previous answers", systemImage: "trash")
                                    .foregroundStyle(Color.destructiveText)
                            }
                            .confirmationDialog(
                                "Remove \(askHistory.answers.count == 1 ? "your previous answer" : "all \(askHistory.answers.count) previous answers")?",
                                isPresented: $confirmingClearAnswers, titleVisibility: .visible
                            ) {
                                Button("Remove All", role: .destructive, action: clearAnswers)
                            } message: {
                                Text("You can undo this right after.")
                            }
                        }
                        if !recents.items.isEmpty {
                            Button {
                                recents.clear()
                                router.notify("Recent searches cleared")
                            } label: {
                                Label("Clear recent searches", systemImage: "clock.arrow.circlepath")
                            }
                        }
                    } header: {
                        Text("On this device")
                    } footer: {
                        Text("Your saved passages, previous answers from Ask and recent searches are kept on this device; there are no accounts.")
                    }
                    .listRowBackground(Color.formRow)
                }

                Section {
                    Toggle(isOn: $askConsented) {
                        Label("Allow AI answers in Ask", systemImage: "questionmark.bubble")
                    }
                    .tint(.brand)
                    .accessibilityIdentifier("askConsentToggle")
                    WebLink(title: "Privacy Policy", symbol: "hand.raised", url: AppConfig.privacyURL)
                    WebLink(title: "Help and support", symbol: "lifepreserver", url: AppConfig.supportURL)
                } header: {
                    Text("Privacy and support")
                } footer: {
                    Text("Searches are sent to Gospel Help to find results. With AI answers on, questions you ask are also sent to Anthropic, whose AI writes the answer.")
                }
                .listRowBackground(Color.formRow)

                Section {
                } footer: {
                    VStack(spacing: 4) {
                        Text("© \(String(Calendar.current.component(.year, from: .now))) Gospel Help")
                        Text("Not affiliated with any religious organization.")
                        Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
                            .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                }
            }
            .scrollContentBackground(.hidden)
            .frame(maxWidth: formWidth)
            .frame(maxWidth: .infinity)
            .background(Color.pageBackground)
            .tabTitle("Settings")
        }
    }

    private func clearSaved() {
        let removed = bookmarks.bookmarks
        bookmarks.clear()
        router.notify("Removed \(removed.count) \(removed.count == 1 ? "passage" : "passages")") {
            bookmarks.restore(removed)
        }
    }

    private func clearAnswers() {
        let removed = askHistory.answers
        askHistory.clear()
        router.notify("Removed \(removed.count) \(removed.count == 1 ? "answer" : "answers")") {
            askHistory.restore(removed)
        }
    }
}

/// A row that opens a page in the browser.
private struct WebLink: View {
    var title: String
    var symbol: String
    var url: URL

    var body: some View {
        Link(destination: url) {
            Label {
                HStack {
                    Text(title).foregroundStyle(Color.primary)
                    Spacer()
                    Image(systemName: "arrow.up.right").font(.footnote).foregroundStyle(.tertiary)
                }
            } icon: {
                Image(systemName: symbol)
            }
        }
    }
}

/// How to add the API's MCP server to an AI agent.
struct MCPView: View {
    @State private var copied = false
    private let tools = ["search", "search_by_reference", "search_similar", "get_passage_context", "get_verse", "list_speakers"]

    private var config: String {
        """
        {
          "mcpServers": {
            "gospel-library-search": {
              "url": "\(AppConfig.mcpURL)"
            }
          }
        }
        """
    }

    var body: some View {
        Form {
            Section {
                Text("Gospel Help is also a remote MCP server. Add its URL to any MCP-capable agent and it can search the scriptures and talks as tools, with no install.")
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
                    // Clear of the row's rounded corners, which clip.
                    .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            }
            Section("Server URL") {
                HStack {
                    Text(AppConfig.mcpURL)
                        .font(.callout.monospaced())
                        .textSelection(.enabled)
                    Spacer()
                    Button {
                        UIPasteboard.general.string = AppConfig.mcpURL
                        copied = true
                        Task {
                            try? await Task.sleep(for: .seconds(1.5))
                            copied = false
                        }
                    } label: {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Copy server URL")
                }
            }
            .listRowBackground(Color.formRow)
            Section("Add to Claude") {
                Label("Open Settings › Connectors", systemImage: "1.circle")
                Label("Choose Add custom connector", systemImage: "2.circle")
                Label("Paste the URL above and connect", systemImage: "3.circle")
            }
            .listRowBackground(Color.formRow)
            Section {
                Text(config)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
            } header: {
                Text("Other platforms")
            } footer: {
                Text("Any client that supports remote MCP (Streamable HTTP).")
            }
            .listRowBackground(Color.formRow)
            Section("Available tools") {
                FlowLayout(spacing: 6) {
                    ForEach(tools, id: \.self) { tool in
                        Text(tool)
                            .font(.footnote.monospaced())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.brand.opacity(0.12), in: .capsule)
                    }
                }
                .padding(.vertical, 4)
            }
            .listRowBackground(Color.formRow)
            Section {
                Link("About MCP", destination: URL(string: "https://modelcontextprotocol.io")!)
            }
            .listRowBackground(Color.formRow)
        }
        .scrollContentBackground(.hidden)
        .frame(maxWidth: formWidth)
        .frame(maxWidth: .infinity)
        .background(Color.pageBackground)
        .navigationTitle("Use with AI agents")
        .navigationBarTitleDisplayMode(.inline)
    }
}
