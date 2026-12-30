import Foundation

/// A list kept whole as one JSON file in Application Support.
struct ListFile<Element: Codable> {
    let url: URL

    init(_ name: String, url: URL? = nil) {
        self.url = url ?? FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appending(path: name)
        if AppConfig.resetState { try? FileManager.default.removeItem(at: self.url) }
    }

    /// Skips entries that don't decode instead of losing the whole list.
    func load() -> [Element] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        return (try? decoder.decode(Lossy.self, from: data))?.items ?? []
    }

    func save(_ items: [Element]) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try encoder.encode(items).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            // Disk full: the list still works for this session.
        }
    }

    private struct Lossy: Decodable {
        var items: [Element]
        init(from decoder: Decoder) throws {
            var c = try decoder.unkeyedContainer()
            var out: [Element] = []
            while !c.isAtEnd {
                if let item = try? c.decode(Element.self) { out.append(item) } else { _ = try? c.decode(JSONValue.self) }
            }
            items = out
        }
    }
}
