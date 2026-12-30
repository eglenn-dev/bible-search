import Foundation
import Testing
@testable import GospelHelp

/// Ask's answers are kept on the device as they finish. Serialized: the
/// model reads the permission from the shared defaults.
@MainActor
@Suite(.serialized) struct AskHistoryTests {
    private let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".json")
    private let passage = Passage(
        apiID: "bible:Hebrews 11:1", source: .bible, reference: "Hebrews 11:1",
        text: "Now faith is the substance of things hoped for", title: nil, url: "https://example.test/heb",
        metadata: ["translation": .string("KJV")])

    private func answer(_ question: String) -> ShareCodec.Answer {
        ShareCodec.Answer(question: question, segments: [AskSegment(text: "Faith is hope.", cites: [1])], citations: [1: passage])
    }

    /// Asks with permission given, on a stream the test drives.
    private func ask(
        _ question: String, into store: AskHistoryStore,
        _ body: (AskModel, AsyncThrowingStream<AskEvent, Error>.Continuation) async throws -> Void
    ) async rethrows {
        let before = AskConsent.granted
        defer { UserDefaults.standard.set(before, forKey: AskConsent.key) }
        UserDefaults.standard.set(true, forKey: AskConsent.key)
        let (stream, continuation) = AsyncThrowingStream.makeStream(of: AskEvent.self, throwing: Error.self)
        let model = AskModel(stream: { _ in stream })
        model.attach(history: store, allowance: AskAllowance(defaults: UserDefaults(suiteName: UUID().uuidString)!))
        model.ask(question)
        try await body(model, continuation)
    }

    private func wait(until done: () -> Bool) async throws {
        for _ in 0..<200 where !done() { try await Task.sleep(for: .milliseconds(10)) }
        try #require(done())
    }

    @Test func aFinishedAnswerIsKeptAcrossLaunches() async throws {
        let store = AskHistoryStore(fileURL: file)
        try await ask("What is faith?", into: store) { model, stream in
            stream.yield(.citation(1, passage))
            stream.yield(.answer([AskSegment(text: "Faith is hope.", cites: [1])]))
            try await wait { model.hasAnswer }
            #expect(store.answers.isEmpty)
            stream.finish()
            try await wait { model.status == .done }
            // Stopping late, or moving on, changes nothing.
            model.stop()
            model.reset()
        }
        let kept = AskHistoryStore(fileURL: file).answers
        try #require(kept.count == 1)
        #expect(kept[0].shareable.question == "What is faith?")
        #expect(kept[0].segments == [AskSegment(text: "Faith is hope.", cites: [1])])
        #expect(kept[0].citations == [1: passage])
    }

    @Test func aStoppedAnswerIsKeptWithWhatItHad() async throws {
        let store = AskHistoryStore(fileURL: file)
        try await ask("What is faith?", into: store) { model, stream in
            stream.yield(.answer([AskSegment(text: "Faith is", cites: [])]))
            try await wait { model.hasAnswer }
            model.stop()
        }
        #expect(store.answers.map(\.segments) == [[AskSegment(text: "Faith is", cites: [])]])
    }

    @Test func failedAndEmptyAnswersAreNotKept() async throws {
        let store = AskHistoryStore(fileURL: file)
        try await ask("What is faith?", into: store) { model, stream in
            stream.yield(.answer([AskSegment(text: "Faith is", cites: [])]))
            stream.finish(throwing: AskError.failed("Cut off."))
            try await wait { model.status == .error }
        }
        try await ask("What is faith?", into: store) { model, stream in
            stream.finish()
            try await wait { model.status == .done }
        }
        await ask("What is faith?", into: store) { model, _ in model.stop() }
        #expect(store.answers.isEmpty)
    }

    @Test func newestFirstUpToTheLimit() {
        let store = AskHistoryStore(fileURL: file)
        for i in 0..<(AskHistoryStore.limit + 5) { store.add(answer("Q\(i)")) }
        #expect(store.answers.count == AskHistoryStore.limit)
        #expect(store.answers.first?.question == "Q\(AskHistoryStore.limit + 4)")
        #expect(store.answers.last?.question == "Q5")
    }

    @Test func removingAndClearingCanBeUndone() {
        let store = AskHistoryStore(fileURL: file)
        for i in 0..<3 { store.add(answer("Q\(i)"), at: Date(timeIntervalSince1970: Double(i))) }
        let middle = store.answers[1]
        store.remove(middle)
        #expect(store.answers.map(\.question) == ["Q2", "Q0"])
        store.restore([middle])
        #expect(store.answers.map(\.question) == ["Q2", "Q1", "Q0"])
        let all = store.answers
        store.clear()
        #expect(AskHistoryStore(fileURL: file).answers.isEmpty)
        store.restore(all)
        #expect(AskHistoryStore(fileURL: file).answers.count == 3)
    }

    @Test func anUnreadableEntryDoesntLoseTheRest() throws {
        AskHistoryStore(fileURL: file).add(answer("What is faith?"))
        var list = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [Any])
        list.insert(["question": "No answer"], at: 0)
        try JSONSerialization.data(withJSONObject: list).write(to: file)
        #expect(AskHistoryStore(fileURL: file).answers.map(\.question) == ["What is faith?"])
    }
}
