import Foundation
import Testing
@testable import GospelHelp

/// Questions are counted on the device. Serialized: the model reads the
/// permission from the shared defaults.
@MainActor
@Suite(.serialized) struct AskAllowanceTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!
    /// 2026-12-30 15:00 UTC.
    private let hour = Date(timeIntervalSince1970: 1_798_642_800)

    private func allowance(at now: Date) -> AskAllowance { AskAllowance(defaults: defaults, now: now) }

    @Test func countsAcrossLaunches() {
        let first = allowance(at: hour)
        #expect(first.leftToday == 30)
        for i in 0..<3 { first.add(at: hour + Double(i)) }
        #expect(first.leftToday == 27)
        #expect(allowance(at: hour + 10).leftToday == 27)
    }

    @Test func tenAnHour() {
        let store = allowance(at: hour)
        for i in 0..<9 { store.add(at: hour + Double(i)) }
        #expect(store.closed == nil)
        store.add(at: hour + 9)
        #expect(store.closed == AskClosed(code: .hourlyLimit, resetAt: hour + 3600))
        store.refresh(now: hour + 3599)
        #expect(store.closed != nil)
        store.refresh(now: hour + 3600)
        #expect(store.closed == nil)
        #expect(store.leftToday == 20)
    }

    @Test func thirtyADayUntilMidnightUTC() {
        let store = allowance(at: hour)
        for i in 0..<30 { store.add(at: hour + Double(i / 10) * 3600 + Double(i)) }
        let midnight = hour + 9 * 3600
        #expect(store.leftToday == 0)
        #expect(store.closed == AskClosed(code: .dailyLimit, resetAt: midnight))
        #expect(allowance(at: midnight - 1).closed?.code == .dailyLimit)
        let next = allowance(at: midnight)
        #expect(next.closed == nil)
        #expect(next.leftToday == 30)
    }

    /// Without it the server applies the website's limits per address.
    @Test func requestsSayTheyComeFromTheApp() {
        #expect(AskService.request("ask").value(forHTTPHeaderField: "X-Gospel-Help-Client") == "ios")
    }

    /// Asks with permission given, on a stream the test drives.
    private func ask(
        _ store: AskAllowance, _ body: (AskModel, AsyncThrowingStream<AskEvent, Error>.Continuation) async throws -> Void
    ) async rethrows {
        let before = AskConsent.granted
        defer { UserDefaults.standard.set(before, forKey: AskConsent.key) }
        UserDefaults.standard.set(true, forKey: AskConsent.key)
        let (stream, continuation) = AsyncThrowingStream.makeStream(of: AskEvent.self, throwing: Error.self)
        let model = AskModel(stream: { _ in stream })
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".json")
        model.attach(history: AskHistoryStore(fileURL: file), allowance: store)
        model.ask("What is faith?")
        try await body(model, continuation)
    }

    private func wait(until done: () -> Bool) async throws {
        for _ in 0..<200 where !done() { try await Task.sleep(for: .milliseconds(10)) }
        try #require(done())
    }

    @Test func acceptedQuestionsCountUnlessTheyFail() async throws {
        let store = allowance(at: .now)
        // Finished.
        try await ask(store) { model, stream in
            stream.yield(.accepted)
            stream.finish()
            try await wait { model.status == .done }
        }
        #expect(store.asked.count == 1)
        // Stopped.
        try await ask(store) { model, stream in
            stream.yield(.accepted)
            try await wait { store.asked.count == 2 }
            model.stop()
        }
        #expect(store.asked.count == 2)
        // Failed.
        try await ask(store) { model, stream in
            stream.yield(.accepted)
            try await wait { store.asked.count == 3 }
            stream.finish(throwing: AskError.failed("Ask hit a problem."))
            try await wait { model.status == .error }
        }
        #expect(store.asked.count == 2)
        // Refused.
        try await ask(store) { model, stream in
            stream.finish(throwing: AskError.closed(AskClosed(code: .budget, resetAt: nil)))
            try await wait { model.closed?.code == .budget }
        }
        #expect(store.asked.count == 2)
    }

    @Test func theLastQuestionIsAnsweredBeforeTheBoxCloses() async throws {
        let store = allowance(at: .now)
        for _ in 0..<9 { store.add() }
        try await ask(store) { model, stream in
            stream.yield(.accepted)
            try await wait { store.closed != nil }
            #expect(model.running && model.closed == nil)
            stream.finish()
            try await wait { model.status == .done }
            #expect(model.closed?.code == .hourlyLimit)
            // Another isn't sent.
            model.ask("What is hope?")
            #expect(model.asked == "What is faith?" && !model.running)
        }
        #expect(store.asked.count == 10)
    }
}
