// run: swiftc -parse-as-library screen.swift tests/screen.test.swift -o /tmp/t && /tmp/t
import AppKit

@main
struct ScreenTest {
    static func main() {
        var failed = false
        func check(_ name: String, _ expected: Int?, _ got: Int?) {
            let shown = "expected \(String(describing: expected)), got \(String(describing: got))"
            print(expected == got ? "ok   \(name)" : "FAIL \(name): \(shown)")
            if expected != got { failed = true }
        }
        // the second one is stacked above the first, the third is left of it
        let frames = [
            NSRect(x: 0, y: 0, width: 1500, height: 1000),
            NSRect(x: -200, y: 1000, width: 1920, height: 1080),
            NSRect(x: -1920, y: 0, width: 1920, height: 1000),
        ]
        func find(_ x: CGFloat, _ y: CGFloat) -> Int? { screenIndex(at: NSPoint(x: x, y: y), in: frames) }

        check("mouse on the first screen", 0, find(700, 500))
        check("mouse on a stacked screen", 1, find(700, 1500))
        check("mouse on a screen with negative coordinates", 2, find(-900, 500))
        check("top edge belongs to the screen below it", 0, find(700, 1000))
        check("top edge of the highest screen", 1, find(700, 2080))
        check("outside every screen", nil, find(5000, 5000))
        exit(failed ? 1 : 0)
    }
}
