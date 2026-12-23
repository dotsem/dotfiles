// The spotlight-like panel. launcher.sh builds it, and finds and opens the apps for it.
// It stays running while hidden, since starting takes ~150 ms; SIGUSR1 shows or hides it.
import AppKit
import SwiftUI

let panelSize = NSSize(width: 640, height: 470)
/// transparent room around the panel for the springs to overshoot and the glass to cast its shadow
let panelMargin: CGFloat = 40
let rowHeight: CGFloat = 44
let script = CommandLine.arguments.dropFirst().first ?? ""

@discardableResult
func runScript(_ arguments: [String]) -> (ok: Bool, output: String) {
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(filePath: "/bin/bash")
    process.arguments = [script] + arguments
    process.standardOutput = pipe
    process.standardError = pipe
    do { try process.run() } catch { return (false, error.localizedDescription) }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus == 0, String(decoding: data, as: UTF8.self))
}

func displayName(_ path: String) -> String {
    // FileManager only answers in the launcher's own language, spotlight's index has the system's
    let indexed = MDItemCreate(nil, path as CFString).flatMap { MDItemCopyAttribute($0, kMDItemDisplayName) as? String }
    let name = indexed ?? FileManager.default.displayName(atPath: path)
    return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
}

@MainActor @Observable
final class Model {
    var apps: [App] = []
    var query = "" { didSet { selected = 0 } }
    var selected = 0
    var shown = false
    /// arrow down on an empty field lists every app
    var browsing = false
    var results: [App] { query.isEmpty && !browsing ? [] : search(apps, query) }

    func reset() {
        query = ""
        browsing = false
    }

    func move(_ step: Int) {
        if query.isEmpty && !browsing { browsing = step > 0; return }
        selected = min(max(selected + step, 0), max(results.count - 1, 0))
    }
}

/// Animatable, because a plain frame height jumps to its end value here.
struct Reveal: ViewModifier, Animatable {
    var height: CGFloat
    var animatableData: CGFloat {
        get { height }
        set { height = newValue }
    }

    func body(content: Content) -> some View {
        content.frame(height: max(height, 0), alignment: .top).clipped()
    }
}

struct LauncherView: View {
    @Bindable var model: Model
    let open: (App) -> Void
    @FocusState private var focused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func spring(_ duration: Double, bounce: Double) -> Animation? {
        reduceMotion ? nil : .spring(duration: duration, bounce: bounce)
    }

    private func resultsHeight(_ results: [App]) -> CGFloat {
        if results.isEmpty { return model.query.isEmpty ? 0 : 57 }
        return min(CGFloat(results.count) * rowHeight + 17, panelSize.height - 56)
    }

    var body: some View {
        let results = model.results
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass").font(.system(size: 20, weight: .medium)).foregroundStyle(.secondary)
                TextField("Open app", text: $model.query)
                    .textFieldStyle(.plain).font(.system(size: 26, weight: .light)).focused($focused)
            }
            .padding(.horizontal, 20).frame(height: 56)
            VStack(spacing: 0) {
                Divider()
                if results.isEmpty {
                    Text("No apps found").foregroundStyle(.secondary).padding(20)
                } else {
                    list(results)
                }
            }
            // typing swaps the rows instantly, only the height springs
            .transaction(value: model.query) { $0.animation = nil }
            .modifier(Reveal(height: resultsHeight(results)))
            .animation(spring(0.35, bounce: 0.35), value: resultsHeight(results))
        }
        .glassEffect(.regular, in: .rect(cornerRadius: 28))
        .scaleEffect(model.shown || reduceMotion ? 1 : 0.9)
        .opacity(model.shown ? 1 : 0)
        .frame(width: panelSize.width)
        .padding(panelMargin)
        .frame(maxHeight: .infinity, alignment: .top)
        .onAppear { focused = true }
    }

    private func list(_ results: [App]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(results.enumerated()), id: \.element.id) { index, app in
                        row(app, selected: index == model.selected).onTapGesture { open(app) }
                    }
                }
                .background(alignment: .top) { highlight }
                .padding(8)
            }
            .scrollIndicators(.never)
            .onChange(of: model.selected) { _, index in
                guard results.indices.contains(index) else { return }
                withAnimation(spring(0.25, bounce: 0)) { proxy.scrollTo(results[index].id) }
            }
        }
    }

    /// One shape that slides between rows.
    private var highlight: some View {
        RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.1)).frame(height: rowHeight)
            .offset(y: CGFloat(model.selected) * rowHeight)
            .animation(spring(0.25, bounce: 0.25), value: model.selected)
    }

    private func row(_ app: App, selected: Bool) -> some View {
        HStack(spacing: 10) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: app.path)).resizable().frame(width: 28, height: 28)
            Text(app.name).font(.system(size: 14, weight: .medium)).lineLimit(1)
            Spacer()
            if selected { Text("↩ open   ⌘↩ go to running").font(.system(size: 11)).foregroundStyle(.secondary) }
        }
        .padding(.horizontal, 10).frame(height: rowHeight)
        .contentShape(.rect)
    }
}

/// Borderless windows refuse the keyboard unless told otherwise.
final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@main @MainActor
struct Launcher {
    static let model = Model()
    // non-activating: the app you came from stays frontmost, so closing never moves focus
    static let panel = Panel(contentRect: NSRect(x: 0, y: 0, width: panelSize.width + 2 * panelMargin,
                                                 height: panelSize.height + 2 * panelMargin),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)

    static func open(_ app: App, mode: String = "new") {
        hide()
        Task {
            let result = await Task.detached { runScript(["open", app.path, mode]) }.value
            guard !result.ok else { return }
            let alert = NSAlert()
            alert.messageText = "Couldn't open \(app.name)"
            alert.informativeText = result.output
            NSApp.activate()
            alert.runModal()
            NSApp.hide(nil)
        }
    }

    static func hide() {
        withAnimation(.easeOut(duration: 0.12)) { model.shown = false } completion: {
            // reopened during the fade
            if model.shown { return }
            panel.orderOut(nil)
            // unanimated, or a quick reopen shows the old list collapsing
            var instant = Transaction()
            instant.disablesAnimations = true
            withTransaction(instant) { model.reset() }
        }
    }

    static func show() {
        // NSScreen.main is the screen with keyboard focus, which can differ from the one with the mouse
        let screens = NSScreen.screens
        let screen = screenIndex(at: NSEvent.mouseLocation, in: screens.map(\.frame)).map { screens[$0] }
        if let area = (screen ?? NSScreen.main)?.visibleFrame {
            // top edge a quarter down the screen, like spotlight
            panel.setFrameOrigin(NSPoint(x: area.midX - panel.frame.width / 2,
                                         y: area.maxY - area.height / 4 + panelMargin - panel.frame.height))
        }
        panel.makeKeyAndOrderFront(nil)
        withAnimation(.spring(duration: 0.3, bounce: 0.4)) { model.shown = true }
        refresh()
    }

    /// Picks up new apps; until it's done the previous list is usable.
    static func refresh() {
        Task {
            let apps = await Task.detached { parseApps(runScript(["list"]).output, displayName: displayName) }.value
            if apps != model.apps { model.apps = apps }
        }
    }

    /// Returns whether the launcher used the key.
    static func handle(_ event: NSEvent) -> Bool {
        if !model.shown { return true } // fading out
        // an accent being composed owns enter, escape and the arrows
        if let editor = panel.firstResponder as? NSTextView, editor.hasMarkedText() { return false }
        switch event.keyCode {
        case 53: hide() // escape
        case 125: model.move(1)
        case 126: model.move(-1)
        case 36, 76: // return, keypad enter
            let results = model.results
            if results.indices.contains(model.selected) {
                open(results[model.selected], mode: event.modifierFlags.contains(.command) ? "focus" : "new")
            }
        default: return false
        }
        return true
    }

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false // it would outline the square window, the glass has its own
        panel.hidesOnDeactivate = false
        panel.contentView = NSHostingView(rootView: LauncherView(model: model) { open($0) })

        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            nonisolated(unsafe) let key = event
            return MainActor.assumeIsolated { handle(key) } ? nil : event
        }
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in
            MainActor.assumeIsolated { if model.shown { hide() } }
        }
        // focus-follows-mouse activates whatever the pointer crosses; only a click should close this
        NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: panel, queue: .main) { _ in
            Task { @MainActor in if model.shown { panel.makeKeyAndOrderFront(nil) } }
        }
        signal(SIGUSR1, SIG_IGN) // its default action would kill the process
        let toggle = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
        toggle.setEventHandler { MainActor.assumeIsolated { model.shown ? hide() : show() } }
        toggle.resume()
        if CommandLine.arguments.contains("--hidden") { refresh() } else { show() }
        app.run()
    }
}
