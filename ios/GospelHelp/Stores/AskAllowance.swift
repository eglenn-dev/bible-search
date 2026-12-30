import Foundation
import Observation

/// How many questions this device has left, counted here rather than by the
/// server. The server counts by IP address, which changes under a VPN or
/// between networks and can be shared, so its number isn't this person's.
@MainActor
@Observable
final class AskAllowance {
    /// The server's own limits per address (api/ask.py), on the same UTC
    /// hours and days, so the two agree for someone whose address stays put.
    nonisolated static let hourly = 10
    nonisolated static let daily = 30

    /// When each of today's questions was asked.
    private(set) var asked: [Date] = []
    /// The limit that's been reached, until it lifts.
    private(set) var closed: AskClosed?
    var leftToday: Int { max(0, Self.daily - asked.count) }

    private let key = "gs-ask-asked"
    private let defaults: UserDefaults
    @ObservationIgnored private var resetTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard, now: Date = .now) {
        self.defaults = defaults
        if AppConfig.resetState { defaults.removeObject(forKey: key) }
        asked = defaults.array(forKey: key) as? [Date] ?? []
        refresh(now: now)
    }

    func add(at date: Date = .now) {
        save(asked + [date])
        refresh(now: date)
    }

    /// Hands back a question that went wrong.
    func remove(_ date: Date, now: Date = .now) {
        guard let index = asked.lastIndex(of: date) else { return }
        var next = asked
        next.remove(at: index)
        save(next)
        refresh(now: now)
    }

    /// Drops questions from other days and works out whether a limit applies.
    func refresh(now: Date = .now) {
        let day = Self.utc.dateInterval(of: .day, for: now)!
        let hour = Self.utc.dateInterval(of: .hour, for: now)!
        let today = asked.filter { $0 >= day.start && $0 < day.end }
        if today != asked { save(today) }
        if today.count >= Self.daily {
            closed = AskClosed(code: .dailyLimit, resetAt: day.end)
        } else if today.count(where: { $0 >= hour.start && $0 < hour.end }) >= Self.hourly {
            closed = AskClosed(code: .hourlyLimit, resetAt: hour.end)
        } else {
            closed = nil
        }

        // Catch up when the limit lifts, or when the day turns over.
        resetTask?.cancel()
        guard !today.isEmpty else { return }
        let wait = (closed?.resetAt ?? day.end).timeIntervalSince(now)
        resetTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, wait) + 1))
            guard !Task.isCancelled else { return }
            self?.refresh()
        }
    }

    private func save(_ next: [Date]) {
        asked = next
        defaults.set(next, forKey: key)
    }

    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
}
