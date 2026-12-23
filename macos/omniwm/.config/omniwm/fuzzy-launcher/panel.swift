// The spotlight-like panel. launcher.sh builds it, and finds and opens the apps for it.
// It stays running while hidden, since starting takes ~150 ms; SIGUSR1 shows or hides it.
import AppKit
import SwiftUI

let panelSize = NSSize(width: 640, height: 470)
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

struct LauncherView: View {
    @Bindable var model: Model
    let open: (App) -> Void
    @FocusState private var focused: Bool

    var body: some View {
        let results = model.results
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass").font(.system(size: 20, weight: .medium)).foregroundStyle(.secondary)
                TextField("Open app", text: $model.query)
                    .textFieldStyle(.plain).font(.system(size: 26, weight: .light)).focused($focused)
            }
            .padding(.horizontal, 20).frame(height: 56)
            if !results.isEmpty {
                Divider()
                list(results)
            } else if !model.query.isEmpty {
                Divider()
                Text("No apps found").foregroundStyle(.secondary).padding(20)
            }
        }
        .glassEffect(.regular, in: .rect(cornerRadius: 28))
        .frame(width: panelSize.width, height: panelSize.height, alignment: .top)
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
                .padding(8)
            }
            .frame(height: min(CGFloat(results.count) * 44 + 16, panelSize.height - 57))
            .onChange(of: model.selected) { _, index in
                if results.indices.contains(index) { proxy.scrollTo(results[index].id) }
            }
        }
    }

    private func row(_ app: App, selected: Bool) -> some View {
        HStack(spacing: 10) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: app.path)).resizable().frame(width: 28, height: 28)
            Text(app.name).font(.system(size: 14, weight: .medium)).lineLimit(1)
            Spacer()
            if selected { Text("↩ open   ⌘↩ go to running").font(.system(size: 11)).foregroundStyle(.secondary) }
        }
        .padding(.horizontal, 10).frame(height: 44)
        .background(selected ? Color.primary.opacity(0.1) : .clear, in: .rect(cornerRadius: 12))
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
    static let panel = Panel(contentRect: NSRect(origin: .zero, size: panelSize),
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
        panel.orderOut(nil)
        model.reset()
    }

    static func show() {
        if let area = NSScreen.main?.visibleFrame {
            // top edge a quarter down the screen, like spotlight
            panel.setFrameOrigin(NSPoint(x: area.midX - panelSize.width / 2,
                                         y: area.maxY - area.height / 4 - panelSize.height))
        }
        panel.makeKeyAndOrderFront(nil)
        // picks up new apps; until it's done the previous list is usable
        Task {
            let apps = await Task.detached { parseApps(runScript(["list"]).output, displayName: displayName) }.value
            if apps != model.apps { model.apps = apps }
        }
    }

    /// Returns whether the launcher used the key.
    static func handle(_ event: NSEvent) -> Bool {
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
            MainActor.assumeIsolated { if panel.isVisible { hide() } }
        }
        // focus-follows-mouse activates whatever the pointer crosses; only a click should close this
        NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: panel, queue: .main) { _ in
            Task { @MainActor in if panel.isVisible { panel.makeKeyAndOrderFront(nil) } }
        }
        signal(SIGUSR1, SIG_IGN) // its default action would kill the process
        let toggle = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
        toggle.setEventHandler { MainActor.assumeIsolated { panel.isVisible ? hide() : show() } }
        toggle.resume()
        show()
        app.run()
    }
}
