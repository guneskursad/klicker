import Foundation
import KlickerCore

func coreKeys() {
    check(KeyNames.name(for: 0) == "KeyA")
    check(KeyNames.name(for: 49) == "Space")
    check(KeyNames.name(for: 36) == "Enter")
    check(KeyNames.name(for: 51) == "Backspace")
    check(KeyNames.name(for: 56) == "ShiftLeft")
    check(KeyNames.name(for: 55) == "MetaLeft")
    check(KeyNames.name(for: 63) == nil, "fn must be unmapped")
}

func lettersAndDigitsExistInBluePack() throws {
    struct Config: Decodable {
        struct Definition: Decodable { let timing: [[Double]] }
        let definitions: [String: Definition]
    }
    let url = soundsDir.appending(path: "clicky-classic/config.json")
    let config = try JSONDecoder().decode(Config.self, from: Data(contentsOf: url))
    let names = (UInt16.min...UInt16.max).compactMap { KeyNames.name(for: $0) }
    let letters = names.filter { $0.hasPrefix("Key") }
    let digits = names.filter { $0.hasPrefix("Digit") }
    check(Set(letters) == Set("ABCDEFGHIJKLMNOPQRSTUVWXYZ".map { "Key\($0)" }) && letters.count == 26)
    check(Set(digits) == Set((0...9).map { "Digit\($0)" }) && digits.count == 10)
    check((letters + digits).allSatisfy { config.definitions[$0] != nil })
}

func autorepeatIsSkipped() {
    var f = KeyEventFilter()
    check(f.direction(kind: .keyDown, keyCode: 0, isAutorepeat: false) == true)
    check(f.direction(kind: .keyDown, keyCode: 0, isAutorepeat: true) == nil)
    check(f.direction(kind: .keyUp, keyCode: 0, isAutorepeat: false) == false)
}

func modifierPressThenRelease() {
    var f = KeyEventFilter()
    check(f.direction(kind: .flagsChanged, keyCode: 56, isAutorepeat: false) == true)
    check(f.direction(kind: .flagsChanged, keyCode: 56, isAutorepeat: false) == false)
}

func capsLockPressOnly() {
    var f = KeyEventFilter()
    check(f.direction(kind: .flagsChanged, keyCode: 57, isAutorepeat: false) == true)
    check(f.direction(kind: .flagsChanged, keyCode: 57, isAutorepeat: false) == true)
}

func mediaKeysDecode() {
    // NX_SYSDEFINED subtype 8: data1 = keyType << 16 | keyState << 8 | repeat; 0xA = down, 0xB = up.
    check(MediaKey.decode(subtype: 8, data1: 0x0000_0A00).map { $0.down && !$0.isRepeat } == true, "volume up down")
    check(MediaKey.decode(subtype: 8, data1: 0x0000_0B00)?.down == false, "volume up release")
    check(MediaKey.decode(subtype: 8, data1: 0x0000_0A01)?.isRepeat == true, "held volume key repeats")
    check(MediaKey.decode(subtype: 8, data1: 0x0010_0A00)?.keyCode != MediaKey.decode(subtype: 8, data1: 0x0000_0A00)?.keyCode, "distinct keys")
    check(MediaKey.decode(subtype: 8, data1: 0x0010_0A00)?.keyCode ?? 0 >= 0x100, "synthetic code outside real keycodes")
    check(MediaKey.decode(subtype: 7, data1: 0x0000_0A00) == nil, "other subtypes ignored")
    check(KeyNames.name(for: MediaKey.decode(subtype: 8, data1: 0x0000_0A00)!.keyCode) == nil, "media keys use the fallback clip")
}
