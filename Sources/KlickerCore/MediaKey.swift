/// Media keys (volume, brightness, play/pause) arrive as NX_SYSDEFINED events, not keyDown/keyUp.
public enum MediaKey {
    /// Decodes an NX_SYSDEFINED event. Returns nil unless it is a media key event (subtype 8).
    /// `keyCode` is synthetic (0x100 + key type), so it never collides with real keycodes.
    public static func decode(subtype: Int16, data1: Int) -> (keyCode: UInt16, down: Bool, isRepeat: Bool)? {
        guard subtype == 8 else { return nil }
        let keyType = (data1 & 0xFFFF_0000) >> 16
        let state = (data1 & 0xFF00) >> 8
        guard state == 0xA || state == 0xB, keyType < 0x100 else { return nil }
        return (UInt16(0x100 + keyType), state == 0xA, data1 & 1 != 0)
    }
}
