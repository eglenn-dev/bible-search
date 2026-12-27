import Foundation
import Testing
@testable import GospelHelp

// Regression tests for bugs found while using the app, against the stubbed
// network in ReviewFixTests.

@Suite @MainActor struct ActiveSearchTests {
    /// Answers searches and "more like this" (`failing` drops the latter).
    private func server(_ flags: SearchModelTests.Flags = .init(), similarDelay: TimeInterval = 0) -> StubServer {
        let server = StubServer()
        server.handle { request in
            let k = Int(request.query("k") ?? "") ?? 20
            guard request.path == "/search/similar" else {
                return .json(results(for: request.query("query") ?? "", k: k))
            }
            if flags.failing { return .offline }
            var body = results(for: "similar", k: k)
            body["seed"] = (results(for: "seed", k: 1)["results"] as! [Any])[0]
            return .json(body, delay: similarDelay)
        }
        return server
    }

    private let passage = Passage(
        apiID: "bible:seed 0", source: .bible, reference: "seed 0", text: "Text.", title: nil,
        url: "https://www.churchofjesuschrist.org/x/0")

    @Test func loadMoreAndFiltersIgnoreUnsentText() async {
        let stub = server()
        let model = SearchModel(api: stub.client())
        model.query = "faith"
        await model.submit()

        // Typed, not searched: "Load more" still means more about faith.
        model.query = "hope"
        await model.loadMore()
        #expect(model.results.count == 30)
        #expect(model.results.allSatisfy { $0.reference.hasPrefix("faith") })

        model.sources = [.bible]
        await model.filtersChanged()
        #expect(model.results.first?.reference == "faith 0")
        #expect(stub.requests.last?.query()?.contains("sources=bible") == true)

        // Even with the field cleared.
        model.query = ""
        model.sources = []
        await model.filtersChanged()
        #expect(stub.requests.count == 4)
        #expect(model.activeQuery == "faith")
    }

    @Test func similarDoesntShowTheOldResultsAsItsOwn() async {
        let model = SearchModel(api: server(similarDelay: 0.3).client())
        model.query = "faith"
        await model.submit()
        let similar = Task { await model.showSimilar(passage) }
        #expect(await eventually { model.similarSeed != nil })
        #expect(model.loading)
        #expect(model.hasSearched)
        #expect(model.results.isEmpty)
        await similar.value
        #expect(model.results.first?.reference == "similar 0")

        // Closing it goes back to the search that was up.
        await model.leaveSimilarAndReturn()
        #expect(model.results.first?.reference == "faith 0")
    }

    @Test func aFailedSimilarSaysSoAlone() async {
        let flags = SearchModelTests.Flags()
        flags.failing = true
        let model = SearchModel(api: server(flags).client())
        model.query = "faith"
        await model.submit()
        await model.showSimilar(passage)
        #expect(model.error != nil)
        #expect(model.results.isEmpty)
        await model.leaveSimilarAndReturn()
        #expect(model.error == nil)
        #expect(model.results.first?.reference == "faith 0")
    }

    @Test func closingSimilarFromTheStartScreenGoesHome() async {
        let stub = server()
        let model = SearchModel(api: stub.client())
        model.query = "never searched"
        await model.showSimilar(passage)
        await model.leaveSimilarAndReturn()
        #expect(!model.hasSearched)
        #expect(stub.requests.count == 1)
    }

    @Test func typingClearsTheFieldsError() async {
        let model = SearchModel(api: server().client())
        await model.submit()
        #expect(model.fieldError == "Please enter a search query.")
        model.query = "f"
        #expect(model.fieldError == nil)
    }
}

@Suite @MainActor struct RequestHandlingTests {
    @Test func beingRateLimitedIsntNotFound() async {
        let stub = StubServer()
        stub.handle { _ in StubReply(status: 429) }
        #expect(await stub.client().verse(reference: "Alma 32:21") == .unavailable)
        stub.handle { _ in StubReply(status: 404) }
        #expect(await stub.client().verse(reference: "Alma 99:99") == .notFound)
    }

    @Test func webSearchLinksDecodePlusAsSpace() {
        #expect(ShareCodec.parse(URL(string: "https://gospel.help/?q=faith+and+hope")!) == .search("faith and hope"))
        #expect(ShareCodec.parse(URL(string: "gospelhelp://open?q=1%2B1%20is")!) == .search("1+1 is"))
    }
}

@Suite @MainActor struct AskDraftTests {
    @Test func stoppingPutsTheQuestionBackUnlessAnotherIsTyped() {
        let model = AskModel()
        model.draft = "What is grace?"
        model.ask(model.question)
        #expect(model.draft.isEmpty)
        model.stop()
        #expect(model.draft == "What is grace?")

        model.ask(model.question)
        model.draft = "What is mercy?"
        model.stop()
        #expect(model.draft == "What is mercy?")
        model.reset()
        #expect(model.draft == "What is mercy?")
    }
}
