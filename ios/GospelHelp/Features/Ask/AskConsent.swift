import SwiftUI

/// Permission to send questions to the AI that answers them. App Review
/// (guideline 5.1.2(i)) wants an app to say when personal data goes to a
/// third-party AI, and to ask first; a question can hold personal details.
/// Settings turns it off again.
enum AskConsent {
    static let key = "gs-ask-ai-consent"

    static var granted: Bool { UserDefaults.standard.bool(forKey: key) }

    /// UI tests start from a fresh install (see `AppConfig.resetState`).
    static func resetIfNeeded() {
        if AppConfig.resetState { UserDefaults.standard.removeObject(forKey: key) }
    }
}

/// Shown in the Ask tab, in place of the question box, until it's allowed.
struct AskConsentCard: View {
    @AppStorage(AskConsent.key) private var granted = false
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Before you ask")
                .font(.display(.title2))
                .accessibilityAddTraits(.isHeader)
            Text("Ask uses AI from another company to write its answers: Claude, made by Anthropic.")
            VStack(alignment: .leading, spacing: 14) {
                point("arrow.up.message", "Your question is sent to Gospel Help’s server, then to Anthropic, along with library passages that may answer it.")
                point("person.crop.circle.badge.xmark", "Gospel Help doesn’t send Anthropic your name, your IP address or your saved passages. Please leave personal details out of your question.")
                point("tray.full", "Gospel Help keeps a log of questions, with the IP address they came from, to run Ask and prevent abuse.")
                point("exclamationmark.bubble", "AI can get things wrong, so every answer links to its sources.")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            VStack(spacing: 10) {
                Button {
                    withAnimation(.smooth) { granted = true }
                } label: {
                    Text("Allow and Continue")
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.onBrand)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(.brand)
                .accessibilityIdentifier("askConsentAllow")
                Button {
                    router.tab = .search
                } label: {
                    Text("Not Now").fontWeight(.semibold).frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
            }
            .controlSize(.large)
            VStack(alignment: .leading, spacing: 6) {
                Text("You can change this in Settings. Search works either way.")
                    .foregroundStyle(.secondary)
                Link("Privacy Policy", destination: AppConfig.privacyURL)
            }
            .font(.footnote)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .padding(.top, 4)
    }

    private func point(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Color.brand)
                .frame(width: 24)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}
