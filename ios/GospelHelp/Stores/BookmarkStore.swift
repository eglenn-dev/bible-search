import Foundation
import Observation

struct Bookmark: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var savedAt: Date
    var passage: Passage

    enum CodingKeys: String, CodingKey { case id, savedAt, passage = "result" }
}

/// Saved passages, on this device only (no accounts), newest first. Each
/// entry keeps the whole passage so Saved opens with no connection.
@MainActor
@Observable
final class BookmarkStore {
    private(set) var bookmarks: [Bookmark] = []
    /// Every key `isSaved` matches against (ids and the pre-id keys).
    private(set) var savedKeys: Set<String> = []

    private let file: ListFile<Bookmark>

    init(fileURL: URL? = nil) {
        file = ListFile("bookmarks.json", url: fileURL)
        set(file.load())
    }

    var count: Int { bookmarks.count }

    func isSaved(_ passage: Passage) -> Bool {
        passage.keys.contains { savedKeys.contains($0) }
    }

    func find(_ passage: Passage) -> Bookmark? {
        let keys = passage.keys
        return bookmarks.first { b in keys.contains(b.id) || b.passage.keys.contains { keys.contains($0) } }
    }

    /// Saves the passage, or removes it when it's already saved.
    @discardableResult
    func toggle(_ passage: Passage) -> Bool {
        if let existing = find(passage) {
            if passage.isExcerpt { return true }
            write(bookmarks.filter { $0 != existing })
            return false
        }
        guard !passage.isExcerpt else { return false }
        write([Bookmark(id: passage.id, savedAt: .now, passage: passage)] + bookmarks)
        keepForOffline(passage)
        return true
    }

    /// Puts back bookmarks that were just removed (the toast's Undo).
    func restore(_ removed: [Bookmark]) {
        let have = Set(bookmarks.map(\.id))
        let merged = bookmarks + removed.filter { !have.contains($0.id) }
        write(merged.sorted { $0.savedAt > $1.savedAt })
    }

    /// Adds passages that aren't saved yet, keeping their order at the top.
    /// Returns how many were new.
    @discardableResult
    func importPassages(_ passages: [Passage]) -> Int {
        var have = savedKeys
        let now = Date.now
        var added: [Bookmark] = []
        for p in passages where !p.isExcerpt && !p.keys.contains(where: have.contains) {
            // Every key: a later copy may only carry the legacy one.
            have.formUnion(p.keys)
            added.append(Bookmark(id: p.id, savedAt: now.addingTimeInterval(-Double(added.count) / 1000), passage: p))
        }
        if !added.isEmpty {
            write(added + bookmarks)
            added.prefix(20).forEach { keepForOffline($0.passage) }
        }
        return added.count
    }

    func remove(_ bookmark: Bookmark) {
        write(bookmarks.filter { $0.id != bookmark.id })
    }

    func clear() { write([]) }

    // A saved passage should still open, surroundings and all, offline.
    private func keepForOffline(_ passage: Passage) {
        guard let id = passage.apiID else { return }
        Task.detached { _ = try? await APIClient.shared.context(id: id) }
    }

    private func write(_ next: [Bookmark]) {
        set(next)
        file.save(next)
    }

    private func set(_ next: [Bookmark]) {
        bookmarks = next
        var keys = Set<String>()
        for b in next {
            keys.insert(b.id)
            b.passage.keys.forEach { keys.insert($0) }
        }
        savedKeys = keys
    }
}
