import CoreGraphics
import Foundation

final class EventSynthesizer: @unchecked Sendable {

    static let shared = EventSynthesizer()

    private let focus = FocusManager.shared
    private let eventSource = CGEventSource(stateID: .privateState)

    // MARK: - Mouse

    func click(at point: CGPoint, clicks: Int = 1, button: CGMouseButton = .left) throws {
        focus.ensureActive()
        try focus.verify()

        // Move the cursor onto the target first so Chromium/Electron and macOS
        // hit-testing register hover/focus before mouseDown.
        let move = CGEvent(
            mouseEventSource: eventSource, mouseType: .mouseMoved,
            mouseCursorPosition: point, mouseButton: button)
        move?.flags = []
        move?.post(tap: .cghidEventTap)
        usleep(15_000)

        let downType: CGEventType = button == .left ? .leftMouseDown : .rightMouseDown
        let upType: CGEventType = button == .left ? .leftMouseUp : .rightMouseUp

        for i in 0..<clicks {
            guard
                let down = CGEvent(
                    mouseEventSource: eventSource, mouseType: downType,
                    mouseCursorPosition: point, mouseButton: button),
                let up = CGEvent(
                    mouseEventSource: eventSource, mouseType: upType,
                    mouseCursorPosition: point, mouseButton: button)
            else { continue }

            down.flags = []
            up.flags = []

            if clicks > 1 {
                down.setIntegerValueField(.mouseEventClickState, value: Int64(i + 1))
                up.setIntegerValueField(.mouseEventClickState, value: Int64(i + 1))
            }

            down.post(tap: .cghidEventTap)
            usleep(25_000)
            up.post(tap: .cghidEventTap)

            if i < clicks - 1 { usleep(50_000) }
        }
    }

    func drag(from start: CGPoint, to end: CGPoint) throws {
        focus.ensureActive()
        try focus.verify()

        let down = CGEvent(
            mouseEventSource: nil, mouseType: .leftMouseDown,
            mouseCursorPosition: start, mouseButton: .left)
        down?.post(tap: .cghidEventTap)
        usleep(50_000)

        let steps = 10
        for i in 1...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let p = CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t)
            let drag = CGEvent(
                mouseEventSource: nil, mouseType: .leftMouseDragged,
                mouseCursorPosition: p, mouseButton: .left)
            drag?.post(tap: .cghidEventTap)
            usleep(10_000)
        }

        let up = CGEvent(
            mouseEventSource: nil, mouseType: .leftMouseUp,
            mouseCursorPosition: end, mouseButton: .left)
        up?.post(tap: .cghidEventTap)
    }

    func scroll(at point: CGPoint, deltaY: Int32) throws {
        focus.ensureActive()
        try focus.verify()

        // Move cursor to position
        let move = CGEvent(
            mouseEventSource: nil, mouseType: .mouseMoved,
            mouseCursorPosition: point, mouseButton: .left)
        move?.post(tap: .cghidEventTap)
        usleep(20_000)

        guard
            let scrollEvent = CGEvent(
                scrollWheelEvent2Source: nil, units: .pixel,
                wheelCount: 1, wheel1: deltaY, wheel2: 0, wheel3: 0)
        else { return }
        scrollEvent.post(tap: .cghidEventTap)
    }

    // MARK: - Keyboard

    func typeText(_ text: String) throws {
        focus.ensureActive()
        try focus.verify()

        // Post one Unicode scalar (1-2 UTF-16 code units) per CGEvent with
        // explicitly cleared flags from a private CGEventSource so prior
        // shortcuts (e.g. Cmd+L) never leak sticky modifiers into typed text.
        var count = 0
        for scalar in text.unicodeScalars {
            if count > 0 && count % 64 == 0 {
                try focus.verify()
            }
            var units = Array(scalar.utf16)

            let keyDown = CGEvent(keyboardEventSource: eventSource, virtualKey: 0, keyDown: true)
            keyDown?.flags = []
            keyDown?.keyboardSetUnicodeString(stringLength: units.count, unicodeString: &units)
            keyDown?.post(tap: .cghidEventTap)

            let keyUp = CGEvent(keyboardEventSource: eventSource, virtualKey: 0, keyDown: false)
            keyUp?.flags = []
            keyUp?.keyboardSetUnicodeString(stringLength: units.count, unicodeString: &units)
            keyUp?.post(tap: .cghidEventTap)

            usleep(8_000)
            count += 1
        }
    }

    func pressKey(keyCode: UInt16, flags: CGEventFlags = []) throws {
        focus.ensureActive()
        try focus.verify()

        let keyDown = CGEvent(keyboardEventSource: eventSource, virtualKey: keyCode, keyDown: true)
        keyDown?.flags = flags
        keyDown?.post(tap: .cghidEventTap)

        usleep(20_000)

        let keyUp = CGEvent(keyboardEventSource: eventSource, virtualKey: keyCode, keyDown: false)
        keyUp?.flags = flags
        keyUp?.post(tap: .cghidEventTap)

        // Clear any synthetic modifier flags from the HID tap state so
        // subsequent keyboard/mouse events never inherit a latched modifier.
        if !flags.isEmpty {
            usleep(10_000)
            let clearModKey: UInt16 =
                flags.contains(.maskCommand) ? 0x37 :
                flags.contains(.maskShift) ? 0x38 :
                flags.contains(.maskAlternate) ? 0x3A :
                flags.contains(.maskControl) ? 0x3B : 0x37
            let clearEvent = CGEvent(keyboardEventSource: eventSource, virtualKey: clearModKey, keyDown: false)
            clearEvent?.type = .flagsChanged
            clearEvent?.flags = []
            clearEvent?.post(tap: .cghidEventTap)
        }
    }
}
