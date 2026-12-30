import Foundation
import Observation

/// An answer Ask gave earlier, whole: its text and the passages it cites.
struct PastAnswer: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    var answeredAt: Date
    var question: String
    var segments: [AskSegment]
    var citations: [Int: Passage]

    var shareable: ShareCodec.Answer {
        ShareCodec.Answer(question: question, segments: segments, citations: citations)
    }
}

/// Ask's answers, kept on this device only, newest first, so reading one
/// again needs no connection and doesn't use up a question.
@MainActor
@Observable
final class AskHistoryStore {
    /// Each answer carries its passages, so the list can't grow forever.
    nonisolated static let limit = 100

    private(set) var answers: [PastAnswer] = []
    private let file: ListFile<PastAnswer>

    init(fileURL: URL? = nil) {
        file = ListFile("ask-history.json", url: fileURL)
        answers = file.load()
    }

    func add(_ answer: ShareCodec.Answer, at date: Date = .now) {
        write([PastAnswer(answeredAt: date, question: answer.question,
                          segments: answer.segments, citations: answer.citations)] + answers)
    }

    func remove(_ answer: PastAnswer) {
        write(answers.filter { $0.id != answer.id })
    }

    func clear() { write([]) }

    /// Puts back answers that were just removed (the toast's Undo).
    func restore(_ removed: [PastAnswer]) {
        let have = Set(answers.map(\.id))
        let merged = answers + removed.filter { !have.contains($0.id) }
        write(merged.sorted { $0.answeredAt > $1.answeredAt })
    }

    private func write(_ next: [PastAnswer]) {
        answers = Array(next.prefix(Self.limit))
        file.save(answers)
    }
}
