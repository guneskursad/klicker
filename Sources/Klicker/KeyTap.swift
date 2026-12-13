import AppKit
import CoreGraphics
import Foundation
import KlickerCore

/// Listen-only global key event tap. Reads key codes only; never text, never logged.
final class KeyTap {
    private let onKey: (_ keyCode: UInt16, _ down: Bool) -> Void
    private var filter = KeyEventFilter()
    private var tap: CFMachPort?

    init(onKey: @escaping (_ keyCode: UInt16, _ down: Bool) -> Void) {
        self.onKey = onKey
    }

    /// Returns false while Input Monitoring is not granted. tapCreate alone is not proof:
    /// without the grant it still returns a tap that never receives events.
    func start() -> Bool {
        if tap != nil { return true }
        guard CGPreflightListenEventAccess() else { return false }
        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
        let mask = types.reduce(CGEventMask(1) << Self.systemDefined) { $0 | (1 << $1.rawValue) }
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                if let refcon {
                    Unmanaged<KeyTap>.fromOpaque(refcon).takeUnretainedValue().handle(type: type, event: event)
                }
                return Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }
        self.tap = tap
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    /// NX_SYSDEFINED: media keys (volume, brightness, play/pause) arrive with this event type.
    private static let systemDefined: UInt32 = 14

    private func handle(type: CGEventType, event: CGEvent) {
        if type.rawValue == Self.systemDefined {
            guard let ns = NSEvent(cgEvent: event),
                  let media = MediaKey.decode(subtype: ns.subtype.rawValue, data1: ns.data1),
                  let down = filter.direction(kind: media.down ? .keyDown : .keyUp,
                                              keyCode: media.keyCode, isAutorepeat: media.isRepeat)
            else { return }
            onKey(media.keyCode, down)
            return
        }
        let kind: KeyEventKind
        switch type {
        case .keyDown: kind = .keyDown
        case .keyUp: kind = .keyUp
        case .flagsChanged: kind = .flagsChanged
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return
        default: return
        }
        let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        let isAutorepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
        if let down = filter.direction(kind: kind, keyCode: keyCode, isAutorepeat: isAutorepeat) {
            onKey(keyCode, down)
        }
    }
}
