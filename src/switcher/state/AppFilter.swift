import Foundation

struct AppFilterChoice: Equatable {
    var pid: pid_t
    var title: String
}

/// Which app the switcher is narrowed to, and the options shown in its filter bar.
/// A nil selection matches every window. Text search is a separate filter and combines with this one.
enum AppFilter {
    static func matches(windowPid: pid_t, selectedPid: pid_t?) -> Bool {
        guard let selectedPid else { return true }
        return windowPid == selectedPid
    }

    /// One choice per pid. Cursor, iTerm2, Google Chrome, ChatGPT, and Sublime Text stay in that order
    /// ahead of the rest, which sort by name. A repeated name gets a " (2)" suffix to distinguish apps.
    static func choices(_ apps: [(pid: pid_t, name: String)], unnamed: String = "App") -> [AppFilterChoice] {
        var seen = Set<pid_t>()
        var unique = [AppFilterChoice]()
        for app in apps {
            guard seen.insert(app.pid).inserted else { continue }
            let trimmed = app.name.trimmingCharacters(in: .whitespacesAndNewlines)
            unique.append(AppFilterChoice(pid: app.pid, title: trimmed.isEmpty ? unnamed : trimmed))
        }
        unique.sort(by: isOrderedBefore)
        var used = Set<String>()
        return unique.map { AppFilterChoice(pid: $0.pid, title: uniqueTitle($0.title, used: &used)) }
    }

    static func resolvedSelection(_ selected: pid_t?, choices: [AppFilterChoice]) -> pid_t? {
        guard let selected else { return nil }
        return choices.contains { $0.pid == selected } ? selected : nil
    }

    static func options(_ choices: [AppFilterChoice]) -> [AppFilterChoice?] {
        [nil] + choices.map(Optional.some)
    }

    private static let preferredTitles = ["Cursor", "iTerm2", "Google Chrome", "ChatGPT", "Sublime Text"]

    private static func isOrderedBefore(_ a: AppFilterChoice, _ b: AppFilterChoice) -> Bool {
        let rankA = preferredRank(a.title)
        let rankB = preferredRank(b.title)
        if rankA != rankB { return rankA < rankB }
        return a.title.localizedCaseInsensitiveCompare(b.title) == .orderedAscending
    }

    private static func preferredRank(_ title: String) -> Int {
        preferredTitles.firstIndex { $0.localizedCaseInsensitiveCompare(title) == .orderedSame } ?? preferredTitles.count
    }

    private static func uniqueTitle(_ name: String, used: inout Set<String>) -> String {
        if used.insert(name).inserted { return name }
        var n = 2
        while true {
            let candidate = "\(name) (\(n))"
            if used.insert(candidate).inserted { return candidate }
            n += 1
        }
    }
}
