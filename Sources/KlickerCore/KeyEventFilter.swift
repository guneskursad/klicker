public enum KeyEventKind: Sendable {
    case keyDown, keyUp, flagsChanged
}

public struct KeyEventFilter {
    private var heldModifiers: Set<UInt16> = []

    public init() {}

    public mutating func direction(kind: KeyEventKind, keyCode: UInt16, isAutorepeat: Bool) -> Bool? {
        switch kind {
        case .keyDown:
            return isAutorepeat ? nil : true
        case .keyUp:
            return false
        case .flagsChanged:
            if keyCode == 57 { return true }
            if heldModifiers.remove(keyCode) != nil { return false }
            heldModifiers.insert(keyCode)
            return true
        }
    }
}
