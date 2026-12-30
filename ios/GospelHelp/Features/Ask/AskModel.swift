import Foundation
import Observation

/// One question, one cited answer. Not a chat: a new question replaces the
/// last answer. Lives above the tab so an answer keeps streaming (and stays
/// readable) while you look at another tab.
@MainActor
@Observable
final class AskModel {
    enum Status { case idle, running, done, error }

    var draft = ""
    private(set) var asked: String?
    private(set) var status: Status = .idle
    private(set) var searches: [String] = []
    private(set) var segments: [AskSegment] = []
    private(set) var citations: [Int: Passage] = [:]
    private(set) var error: String?
    /// The server refusing questions: the day's budget is spent, or too many
    /// came from this address.
    private var refused: AskClosed?
    /// How many questions this device has left.
    private(set) var allowance: AskAllowance?

    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var reopenTask: Task<Void, Never>?
    /// Bumped by every question, so a status check that started before one
    /// can't reopen the box after a refusal.
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var history: AskHistoryStore?
    @ObservationIgnored private let stream: (String) -> AsyncThrowingStream<AskEvent, Error>

    /// Tests pass a stubbed stream.
    init(stream: @escaping (String) -> AsyncThrowingStream<AskEvent, Error> = AskService.ask) {
        self.stream = stream
    }

    /// Where answers are kept once they're finished, and questions counted.
    func attach(history: AskHistoryStore, allowance: AskAllowance) {
        self.history = history
        self.allowance = allowance
    }

    static let examples = [
        "How can I keep my faith when I have doubts?",
        "What do the scriptures teach about grace?",
        "What has President Nelson taught about the gathering of Israel?",
        "Why do we partake of the sacrament each week?",
    ]

    var running: Bool { status == .running }
    /// What's closing the box. The last question's answer arrives first.
    var closed: AskClosed? { running ? nil : allowance?.closed ?? refused }
    var question: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }
    var hasAnswer: Bool { segments.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } }

    func canAsk(online: Bool) -> Bool {
        online && closed == nil && !running && question.count >= 3
    }

    var sources: [(n: Int, passage: Passage)] {
        citations.keys.sorted().map { ($0, citations[$0]!) }
    }

    /// A finished answer (or one stopped partway) can be shared.
    var shareable: ShareCodec.Answer? {
        guard let asked, status == .done, hasAnswer else { return nil }
        return ShareCodec.Answer(question: asked, segments: segments, citations: citations)
    }

    /// Checks the limits before anyone types (each time the tab opens).
    func refreshStatus() async {
        allowance?.refresh()
        let started = generation
        do {
            let next = try await AskService.status()
            guard started == generation, !running else { return }
            setRefused(next)
        } catch {}
    }

    func ask(_ text: String) {
        // The tab hides the question box until then; nothing leaves without it.
        guard AskConsent.granted else { return }
        allowance?.refresh()
        guard allowance?.closed == nil else { return }
        task?.cancel()
        generation += 1
        // Retrying, or tapping an example, leaves a half-typed question alone.
        if question == text { draft = "" }
        asked = text
        status = .running
        searches = []
        segments = []
        citations = [:]
        error = nil
        let events = stream(text)
        task = Task { [weak self] in
            var counted: Date?
            do {
                for try await event in events {
                    guard let self, !Task.isCancelled else { return }
                    switch event {
                    case .accepted:
                        let now = Date.now
                        self.allowance?.add(at: now)
                        counted = now
                    case .search(let q): self.searches.append(q)
                    case .answer(let s): self.segments = s
                    case .citation(let n, let p): self.citations[n] = p
                    case .reset: self.citations = [:]
                    }
                }
                guard let self, !Task.isCancelled else { return }
                self.finish()
            } catch {
                guard let self, !Task.isCancelled else { return }
                if case AskError.closed(let closed) = error {
                    // Not a failure: close the box and keep the question.
                    self.setRefused(closed)
                    self.asked = nil
                    self.status = .idle
                    self.putBack(text)
                    return
                }
                if let counted { self.allowance?.remove(counted) }
                self.error = (error as? LocalizedError)?.errorDescription ?? "Ask hit a problem."
                self.status = .error
            }
        }
    }

    func retry() {
        if let asked { ask(asked) }
    }

    func stop() {
        guard running else { return }
        task?.cancel()
        if hasAnswer {
            finish()
        } else {
            // Nothing to keep: put the question back to edit or re-ask.
            status = .idle
            putBack(asked ?? "")
            asked = nil
        }
    }

    private func finish() {
        status = .done
        if let shareable { history?.add(shareable) }
    }

    /// Returns a question to the field, unless another is being typed there.
    private func putBack(_ text: String) {
        if question.isEmpty { draft = text }
    }

    func reset() {
        task?.cancel()
        asked = nil
        status = .idle
        searches = []
        segments = []
        citations = [:]
        error = nil
    }

    private func setRefused(_ next: AskClosed?) {
        refused = next
        reopenTask?.cancel()
        guard let reset = next?.resetAt else { return }
        // Reopen when the limit lifts, then confirm with a fresh check.
        reopenTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, reset.timeIntervalSinceNow) + 2))
            guard !Task.isCancelled, let self else { return }
            self.refused = nil
            await self.refreshStatus()
        }
    }
}
