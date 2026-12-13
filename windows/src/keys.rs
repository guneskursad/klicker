use std::collections::HashSet;

/// Long keys with stabilizer wires: on a real keyboard they sound deeper and louder.
pub const STABILIZED: [&str; 6] = ["Space", "Enter", "NumpadEnter", "Backspace", "ShiftLeft", "ShiftRight"];

pub fn is_stabilized(name: Option<&str>) -> bool {
    name.is_some_and(|n| STABILIZED.contains(&n))
}

/// Maps a PC set-1 scan code (as in KBDLLHOOKSTRUCT) to the Mechvibes / W3C `code` key name.
/// Unknown keys return None and play a fallback clip.
pub fn name(scan: u32, extended: bool) -> Option<&'static str> {
    let n = if extended {
        match scan {
            0x1C => "NumpadEnter",
            0x1D => "ControlRight",
            0x35 => "NumpadDivide",
            0x38 => "AltRight",
            0x45 => "NumLock",
            0x47 => "Home",
            0x48 => "ArrowUp",
            0x49 => "PageUp",
            0x4B => "ArrowLeft",
            0x4D => "ArrowRight",
            0x4F => "End",
            0x50 => "ArrowDown",
            0x51 => "PageDown",
            0x52 => "Insert",
            0x53 => "Delete",
            0x5B => "MetaLeft",
            0x5C => "MetaRight",
            0x5D => "ContextMenu",
            _ => return None,
        }
    } else {
        match scan {
            0x01 => "Escape",
            0x02 => "Digit1", 0x03 => "Digit2", 0x04 => "Digit3", 0x05 => "Digit4", 0x06 => "Digit5",
            0x07 => "Digit6", 0x08 => "Digit7", 0x09 => "Digit8", 0x0A => "Digit9", 0x0B => "Digit0",
            0x0C => "Minus", 0x0D => "Equal", 0x0E => "Backspace", 0x0F => "Tab",
            0x10 => "KeyQ", 0x11 => "KeyW", 0x12 => "KeyE", 0x13 => "KeyR", 0x14 => "KeyT",
            0x15 => "KeyY", 0x16 => "KeyU", 0x17 => "KeyI", 0x18 => "KeyO", 0x19 => "KeyP",
            0x1A => "BracketLeft", 0x1B => "BracketRight", 0x1C => "Enter", 0x1D => "ControlLeft",
            0x1E => "KeyA", 0x1F => "KeyS", 0x20 => "KeyD", 0x21 => "KeyF", 0x22 => "KeyG",
            0x23 => "KeyH", 0x24 => "KeyJ", 0x25 => "KeyK", 0x26 => "KeyL",
            0x27 => "Semicolon", 0x28 => "Quote", 0x29 => "Backquote", 0x2A => "ShiftLeft", 0x2B => "Backslash",
            0x2C => "KeyZ", 0x2D => "KeyX", 0x2E => "KeyC", 0x2F => "KeyV", 0x30 => "KeyB",
            0x31 => "KeyN", 0x32 => "KeyM",
            0x33 => "Comma", 0x34 => "Period", 0x35 => "Slash", 0x36 => "ShiftRight",
            0x37 => "NumpadMultiply", 0x38 => "AltLeft", 0x39 => "Space", 0x3A => "CapsLock",
            0x3B => "F1", 0x3C => "F2", 0x3D => "F3", 0x3E => "F4", 0x3F => "F5",
            0x40 => "F6", 0x41 => "F7", 0x42 => "F8", 0x43 => "F9", 0x44 => "F10",
            0x46 => "ScrollLock",
            0x47 => "Numpad7", 0x48 => "Numpad8", 0x49 => "Numpad9", 0x4A => "NumpadSubtract",
            0x4B => "Numpad4", 0x4C => "Numpad5", 0x4D => "Numpad6", 0x4E => "NumpadAdd",
            0x4F => "Numpad1", 0x50 => "Numpad2", 0x51 => "Numpad3", 0x52 => "Numpad0", 0x53 => "NumpadDecimal",
            0x56 => "IntlBackslash", 0x57 => "F11", 0x58 => "F12",
            _ => return None,
        }
    };
    Some(n)
}

/// Windows repeats WM_KEYDOWN while a key is held; play only the first press of each hold.
#[derive(Default)]
pub struct RepeatFilter {
    held: HashSet<(u32, bool)>,
}

impl RepeatFilter {
    /// Returns Some(down) for an event that should play, None for an autorepeat.
    pub fn direction(&mut self, scan: u32, extended: bool, down: bool) -> Option<bool> {
        if down {
            self.held.insert((scan, extended)).then_some(true)
        } else {
            self.held.remove(&(scan, extended));
            Some(false)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn maps_common_keys() {
        assert_eq!(name(0x1E, false), Some("KeyA"));
        assert_eq!(name(0x39, false), Some("Space"));
        assert_eq!(name(0x1C, false), Some("Enter"));
        assert_eq!(name(0x1C, true), Some("NumpadEnter"));
        assert_eq!(name(0x48, true), Some("ArrowUp"));
        assert_eq!(name(0x48, false), Some("Numpad8"));
        assert_eq!(name(0x7F, false), None);
    }

    #[test]
    fn autorepeat_plays_once() {
        let mut f = RepeatFilter::default();
        assert_eq!(f.direction(0x1E, false, true), Some(true));
        assert_eq!(f.direction(0x1E, false, true), None);
        assert_eq!(f.direction(0x1E, false, false), Some(false));
        assert_eq!(f.direction(0x1E, false, true), Some(true));
    }

    #[test]
    fn stabilized_keys() {
        assert!(is_stabilized(Some("Space")));
        assert!(!is_stabilized(Some("KeyA")));
        assert!(!is_stabilized(None));
    }
}
