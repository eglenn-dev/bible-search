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

    @Test func changingFiltersKeepsTheSearchOnItsWay() async {
        let stub = StubServer()
        stub.handle { request in
            let query = request.query("query") ?? ""
            return .json(results(for: query, k: 20), delay: query == "hope" ? 0.3 : 0)
        }
        let model = SearchModel(api: stub.client())
        model.query = "faith"
        await model.submit()
        model.query = "hope"
        let hope = Task { await model.submit() }
        #expect(await eventually { model.loading })

        // More of the old results can't overtake it, and new filters apply to it.
        await model.loadMore()
        #expect(model.loading)
        model.sources = [.bible]
        model.resultCount = 50
        let filtered = Task { await model.filtersChanged() }
        #expect(await eventually { stub.requests.count == 3 })
        #expect(model.loading)
        await hope.value
        await filtered.value
        #expect(model.results.first?.reference == "hope 0")
        #expect(stub.requests.last?.query()?.contains("sources=bible") == true)
        #expect(stub.requests.last?.query()?.contains("k=50") == true)
    }

    @Test func closingSimilarKeepsASearchOnItsWay() async {
        let stub = StubServer()
        stub.handle { request in
            let query = request.query("query")
            var body = results(for: query ?? "similar", k: 20)
            if query == nil { body["seed"] = (results(for: "seed", k: 1)["results"] as! [Any])[0] }
            return .json(body, delay: query == "hope" ? 0.3 : 0)
        }
        let model = SearchModel(api: stub.client())
        model.query = "faith"
        await model.submit()
        await model.showSimilar(passage)
        model.query = "hope"
        let hope = Task { await model.submit() }
        #expect(await eventually { model.loading })
        await model.leaveSimilarAndReturn()
        #expect(model.similarSeed == nil)
        #expect(model.loading)
        await hope.value
        #expect(model.results.first?.reference == "hope 0")
    }

    @Test func aFailedSearchWithNothingElseToShowSaysSo() async {
        let stub = StubServer()
        stub.handle { request in
            let query = request.query("query")
            if query == "hope" { return StubReply(status: 500, delay: 0.3) }
            var body = results(for: query ?? "similar", k: 20)
            if query == nil { body["seed"] = (results(for: "seed", k: 1)["results"] as! [Any])[0] }
            return .json(body)
        }
        let model = SearchModel(api: stub.client())
        model.query = "faith"
        await model.submit()
        await model.showSimilar(passage)
        model.query = "hope"
        let hope = Task { await model.submit() }
        #expect(await eventually { model.loading })
        await model.leaveSimilarAndReturn()
        await hope.value
        // Not "No results for faith".
        #expect(model.results.isEmpty)
        #expect(model.error != nil)
    }

    @Test func closingSimilarWhileItLoadsKeepsTheSpinner() async {
        let stub = StubServer()
        stub.handle { request in
            var body = results(for: request.query("query") ?? "similar", k: 20)
            body["seed"] = (results(for: "seed", k: 1)["results"] as! [Any])[0]
            return .json(body, delay: 0.3)
        }
        let model = SearchModel(api: stub.client())
        model.query = "faith"
        await model.submit()
        let similar = Task { await model.showSimilar(passage) }
        #expect(await eventually { model.similarSeed != nil })
        let back = Task { await model.leaveSimilarAndReturn() }
        #expect(await eventually { model.similarSeed == nil })
        #expect(await eventually { stub.requests.count == 3 })
        // Not "No results for faith".
        #expect(model.loading)
        await similar.value
        await back.value
        #expect(model.results.first?.reference == "faith 0")
    }

    @Test func returnDuringAReferenceCheckWaitsForTheAnswer() async {
        let stub = StubServer()
        stub.handle { _ in StubReply(status: 404, delay: 0.3) }
        let model = SearchModel(api: stub.client())
        model.queryType = .scripture
        model.reference = "Alma 99:99"
        #expect(await eventually { stub.requests.count == 1 })
        await model.submit()
        #expect(model.referenceCheck == .notFound)
        #expect(!model.hasSearched)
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

    @Test func hugeStatsNumbersAreSkipped() throws {
        struct Row: Decodable {
            enum CodingKeys: CodingKey { case n }
            var n: Int?
            init(from decoder: Decoder) throws { n = try decoder.container(keyedBy: CodingKeys.self).int(.n) }
        }
        #expect(try JSONDecoder().decode(Row.self, from: Data(#"{"n":1e300}"#.utf8)).n == nil)
        #expect(try JSONDecoder().decode(Row.self, from: Data(#"{"n":2.6}"#.utf8)).n == 3)
    }

    @Test func webSearchLinksDecodePlusAsSpace() {
        #expect(ShareCodec.parse(URL(string: "https://gospel.help/?q=faith+and+hope")!) == .search("faith and hope"))
        #expect(ShareCodec.parse(URL(string: "gospelhelp://open?q=1%2B1%20is")!) == .search("1+1 is"))
    }
}

@Suite @MainActor struct AskDraftTests {
    @Test func stoppingPutsTheQuestionBackUnlessAnotherIsTyped() {
        let before = AskConsent.granted
        defer { UserDefaults.standard.set(before, forKey: AskConsent.key) }
        let model = AskModel()
        model.draft = "What is grace?"

        // Without permission nothing is sent, and the draft is left alone.
        UserDefaults.standard.set(false, forKey: AskConsent.key)
        model.ask(model.question)
        #expect(!model.running)
        #expect(model.draft == "What is grace?")

        UserDefaults.standard.set(true, forKey: AskConsent.key)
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
