import AppKit

/// Index of the screen the mouse is on, in AppKit's bottom-up coordinates.
func screenIndex(at mouse: NSPoint, in frames: [NSRect]) -> Int? {
    // not contains(): it leaves out the top edge, where the mouse rests when pushed all the way up
    frames.firstIndex { NSMouseInRect(mouse, $0, false) }
}
