import Foundation

struct App: Identifiable, Equatable {
    let name: String
    /// file name, which stays english when the system language isn't
    let alias: String
    let path: String
    var id: String { path }
}

/// Reads launcher.sh's "name<tab>path" lines.
func parseApps(_ list: String, displayName: (String) -> String) -> [App] {
    list.split(separator: "\n").compactMap { line in
        let parts = line.split(separator: "\t", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return nil }
        return App(name: displayName(parts[1]), alias: parts[0], path: parts[1])
    }
}

private func fold(_ text: String) -> String {
    // names can hide format characters: a soft hyphen in "Reken-machine", a direction mark in "WhatsApp"
    String(String.UnicodeScalarView(text.unicodeScalars.filter { $0.properties.generalCategory != .format }))
        .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
}

/// Lower is better, nil is no match.
private func score(_ query: String, _ name: String) -> Int? {
    let name = fold(name)
    if name.hasPrefix(query) { return 0 }
    if name.contains(" " + query) { return 1 }
    let initials = String(name.split(separator: " ").compactMap(\.first))
    if initials.hasPrefix(query) { return 2 }
    if name.contains(query) { return 3 }
    var rest = Substring(query)
    for character in name where character == rest.first { rest = rest.dropFirst() }
    return rest.isEmpty ? 4 : nil
}

func search(_ apps: [App], _ query: String) -> [App] {
    let query = fold(query.trimmingCharacters(in: .whitespaces))
    return apps
        .compactMap { app in
            [app.name, app.alias].compactMap { score(query, $0) }.min().map { (app: app, score: $0) }
        }
        .sorted {
            $0.score != $1.score ? $0.score < $1.score : fold($0.app.name) < fold($1.app.name)
        }
        .map(\.app)
}
