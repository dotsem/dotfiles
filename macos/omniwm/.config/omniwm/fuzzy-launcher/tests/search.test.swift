// run: swiftc -parse-as-library search.swift tests/search.test.swift -o /tmp/t && /tmp/t
import Foundation

@main
struct SearchTest {
    static func main() {
        var failed = false
        func check(_ name: String, _ expected: [String], _ got: [String]) {
            print(expected == got ? "ok   \(name)" : "FAIL \(name): expected \(expected), got \(got)")
            if expected != got { failed = true }
        }
        func app(_ name: String, _ alias: String? = nil) -> App {
            App(name: name, alias: alias ?? name, path: "/A/\(alias ?? name).app")
        }
        let apps = [
            app("Alacritty"), app("Brave Browser"), app("Google Chrome"), app("Notities", "Notes"),
            app("Reken\u{AD}machine", "Calculator"), app("Visual Studio Code"), app("Xcode"), app("Café"),
        ]
        func find(_ query: String) -> [String] { search(apps, query).map(\.alias) }

        check("start of the name", ["Brave Browser"], find("bra"))
        check("start of a later word", ["Google Chrome"], find("chro"))
        check("a word start beats the middle of a word", ["Visual Studio Code", "Xcode"], find("code"))
        check("initials", ["Visual Studio Code"], find("vsc"))
        check("skipped letters", ["Alacritty"], find("alcrt"))
        check("english name on a dutch system", ["Calculator"], find("calcu"))
        check("translated name, ignoring its soft hyphen", ["Calculator"], find("rekenm"))
        check("an invisible first character doesn't lower the rank", ["WhatsApp", "Wide Hat"],
              search([app("Wide Hat"), app("\u{200E}WhatsApp", "WhatsApp")], "wh").map(\.alias))
        check("accents and case don't matter", ["Café"], find("CAFE"))
        check("surrounding spaces don't matter", ["Brave Browser"], find(" bra "))
        check("words can be typed with a space", ["Google Chrome"], find("google chr"))
        check("no match", [], find("zzz"))
        check("an empty query lists everything by name",
              ["Alacritty", "Brave Browser", "Café", "Google Chrome", "Notes", "Calculator", "Visual Studio Code", "Xcode"],
              find(""))
        check("parses the app list, skipping broken lines", ["/A/Zed.app"],
              parseApps("Zed\t/A/Zed.app\nbroken\n", displayName: { _ in "Zed" }).map(\.path))
        exit(failed ? 1 : 0)
    }
}
