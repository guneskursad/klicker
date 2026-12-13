import AVFoundation
import Foundation
import KlickerCore

// Public packs in sounds/. Personal-use packs live in the git-ignored sounds-local/ and are not checked.
let packIDs = ["clicky-classic", "linear-classic", "thock-dome", "tactile-bump", "linear-smooth",
               "linear-deep", "clicky-heavy", "clicky-bright", "linear-dense", "clicky-mini",
               "clicky-crisp", "linear-firm", "linear-pure", "linear-muted"]

// These recordings have press sounds only; key release stays silent.
let pressOnlyPacks: Set<String> = ["linear-muted"]

func packLoads() throws {
    for id in packIDs {
        let p = try SoundPack.load(folder: soundsDir.appending(path: id))
        for (k, d) in [("KeyA", true), ("KeyA", false), ("Space", true), ("Space", false), ("Enter", true), ("Backspace", true)]
        where d || !pressOnlyPacks.contains(id) {
            check((p.clip(for: k, down: d)?.frameLength ?? 0) > 0, "\(id) \(k) down=\(d)")
        }
    }
}

func spriteClipLength() throws {
    let folder = soundsDir.appending(path: "clicky-classic")
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: folder.appending(path: "config.json"))) as! [String: Any]
    let timing = ((json["definitions"] as! [String: Any])["KeyA"] as! [String: Any])["timing"] as! [[Double]]
    let p = try SoundPack.load(folder: folder)
    let expected = (timing[0][1] - timing[0][0]) / 1000 * p.format.sampleRate
    let got = Double(p.clip(for: "KeyA", down: true)?.frameLength ?? 0)
    check(abs(got - expected) <= 1, "KeyA press frames \(got) vs \(expected)")
}

func unknownKeyUsesFallback() throws {
    for id in ["clicky-classic", "tactile-bump"] {
        let p = try SoundPack.load(folder: soundsDir.appending(path: id))
        check(p.clip(for: nil, down: true) != nil, "\(id) nil key")
        check(p.clip(for: "F13", down: true) != nil, "\(id) F13")
    }
}

func loadAllOrderAndNames() {
    let names = SoundPack.loadAll(in: soundsDir).map(\.name)
    check(names == ["Clicky Classic", "Linear Classic", "Clicky Bright", "Clicky Crisp", "Clicky Heavy",
                   "Clicky Mini", "Linear Deep", "Linear Dense", "Linear Firm", "Linear Muted", "Linear Pure",
                   "Linear Smooth", "Tactile Bump", "Thock Dome"], "\(names)")
    let brands = ["keychron", "cherry", "gateron", "kailh", "topre", "holy", "panda", "nk ", "novelkeys", "rk61", "royal"]
    let ids = SoundPack.loadAll(in: soundsDir).flatMap { [$0.name.lowercased(), $0.id.lowercased()] }
    check(!ids.contains { id in brands.contains { id.contains($0) } }, "no brand names in menu names or folder ids")
}

func loadAllSkipsBrokenFolder() throws {
    let tmp = FileManager.default.temporaryDirectory.appending(path: "klicker-check-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: tmp) }
    try FileManager.default.createDirectory(at: tmp.appending(path: "broken"), withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: tmp.appending(path: "bad-config"), withIntermediateDirectories: true)
    try Data("{not json".utf8).write(to: tmp.appending(path: "bad-config/config.json"))
    try FileManager.default.copyItem(at: soundsDir.appending(path: "tactile-bump"), to: tmp.appending(path: "tactile-bump"))
    check(SoundPack.loadAll(in: tmp).map(\.name) == ["Tactile Bump"])
}

func rmsDB(_ b: AVAudioPCMBuffer) -> Double {
    var sum = 0.0
    let n = Int(b.frameLength), chs = Int(b.format.channelCount)
    for ch in 0..<chs { for i in 0..<n { let v = Double(b.floatChannelData![ch][i]); sum += v * v } }
    return 10 * log10(sum / Double(max(1, n * chs)) + 1e-12)
}

let stabilizerKeys = ["Space", "Enter", "Backspace"]

func lettersHaveEvenLoudness() throws {
    for id in ["clicky-classic", "linear-classic", "thock-dome"] {
        let p = try SoundPack.load(folder: soundsDir.appending(path: id))
        let levels = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".compactMap { p.clip(for: "Key\($0)", down: true).map(rmsDB) }
        let spread = levels.max()! - levels.min()!
        check(spread <= 3, "\(id) letter loudness spread \(spread) dB")
    }
}

func stabilizerKeysStandOut() throws {
    for id in packIDs {
        let p = try SoundPack.load(folder: soundsDir.appending(path: id))
        let letters = (0..<20).compactMap { _ in p.clip(for: "KeyA", down: true).map(rmsDB) }.sorted()
        let median = letters[letters.count / 2]
        for key in stabilizerKeys {
            let level = rmsDB(p.clip(for: key, down: true)!)
            // balance() caps gain at +12 dB, so a very quiet source clip can land just under +1 dB
            check(level >= median + 0.9, "\(id) \(key) \(level) dB vs letters \(median) dB")
        }
    }
}

func stabilizerKeysPlayLower() {
    for key in stabilizerKeys + ["ShiftLeft", "ShiftRight", "NumpadEnter"] {
        check(SoundEngine.playbackRate(for: key) == 0.94, key)
    }
    let rates = (0..<200).map { _ in SoundEngine.playbackRate(for: "KeyA") }
    check(rates.allSatisfy { (0.98...1.02).contains($0) }, "letters vary within ±2%")
    check(Set(rates).count > 1, "letters vary at all")
    check((0.98...1.02).contains(SoundEngine.playbackRate(for: nil)))
}
