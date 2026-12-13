import AVFoundation
import Foundation

public enum SoundPackError: Error {
    case unknownFormat(URL)
    case badConfig(URL)
    case missingAudio(URL)
}

/// One keyboard sound pack, fully decoded into small per-key clips.
public final class SoundPack: @unchecked Sendable {
    public let id: String
    public let name: String
    public let format: AVAudioFormat

    private let press: [String: AVAudioPCMBuffer]
    private let release: [String: AVAudioPCMBuffer]
    private let fallbackPress: [AVAudioPCMBuffer]
    private let fallbackRelease: [AVAudioPCMBuffer]

    // Neutral names: no keyboard or switch brand names in the menu.
    static let displayNames = [
        "clicky-classic": "Clicky Classic",
        "linear-classic": "Linear Classic",
        "thock-dome": "Thock Dome",
        "tactile-bump": "Tactile Bump",
        "linear-smooth": "Linear Smooth",
        "clicky-studio": "Clicky Studio",
        "linear-heavy": "Linear Heavy",
        "clicky-compact": "Clicky Compact",
        "linear-office": "Linear Office",
        "linear-deep": "Linear Deep",
        "clicky-heavy": "Clicky Heavy",
    ]
    static let pinnedOrder = ["clicky-classic", "linear-classic"]

    private init(id: String, name: String, format: AVAudioFormat,
                 press: [String: AVAudioPCMBuffer], release: [String: AVAudioPCMBuffer],
                 fallbackPress: [AVAudioPCMBuffer], fallbackRelease: [AVAudioPCMBuffer]) {
        self.id = id
        self.name = name
        self.format = format
        self.press = press
        self.release = release
        self.fallbackPress = fallbackPress
        self.fallbackRelease = fallbackRelease
    }

    /// Clip for a Mechvibes key name (`KeyA`, `Space`, ...). Unknown or nil names get a fallback clip.
    public func clip(for keyName: String?, down: Bool) -> AVAudioPCMBuffer? {
        let table = down ? press : release
        if let keyName, let clip = table[keyName] { return clip }
        return (down ? fallbackPress : fallbackRelease).randomElement()
    }

    public static func load(folder: URL) throws -> SoundPack {
        let id = folder.lastPathComponent
        let fm = FileManager.default
        if fm.fileExists(atPath: folder.appending(path: "config.json").path) {
            return try loadMechvibes(folder: folder, id: id)
        }
        if fm.fileExists(atPath: folder.appending(path: "press").path) {
            return try loadPressRelease(folder: folder, id: id)
        }
        throw SoundPackError.unknownFormat(folder)
    }

    /// Loads every pack folder in `directory`; broken folders are skipped.
    public static func loadAll(in directory: URL) -> [SoundPack] {
        let folders = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        let packs = folders
            .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
            .compactMap { folder -> SoundPack? in
                do { return try load(folder: folder) } catch {
                    FileHandle.standardError.write(Data("klicker: skipped pack \(folder.lastPathComponent): \(error)\n".utf8))
                    return nil
                }
            }
        return packs.sorted { a, b in
            let ia = pinnedOrder.firstIndex(of: a.id) ?? Int.max
            let ib = pinnedOrder.firstIndex(of: b.id) ?? Int.max
            return ia != ib ? ia < ib : a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
    }

    // MARK: Format A — Mechvibes v2 sprite

    private struct MechvibesConfig: Decodable {
        struct Definition: Decodable { let timing: [[Double]] }
        let name: String?
        let audio_file: String
        let definitions: [String: Definition]
    }

    private static func loadMechvibes(folder: URL, id: String) throws -> SoundPack {
        let configURL = folder.appending(path: "config.json")
        guard let config = try? JSONDecoder().decode(MechvibesConfig.self, from: Data(contentsOf: configURL)) else {
            throw SoundPackError.badConfig(configURL)
        }
        let sprite = try decode(folder.appending(path: config.audio_file))
        let rate = sprite.format.sampleRate
        func slice(_ range: [Double]) -> AVAudioPCMBuffer? {
            guard range.count == 2 else { return nil }
            let start = AVAudioFramePosition(range[0] / 1000 * rate)
            let end = AVAudioFramePosition(range[1] / 1000 * rate)
            return copy(sprite, from: start, to: end)
        }
        var press: [String: AVAudioPCMBuffer] = [:]
        var release: [String: AVAudioPCMBuffer] = [:]
        for (key, def) in config.definitions {
            if def.timing.count > 0, let c = slice(def.timing[0]) { press[key] = c }
            if def.timing.count > 1, let c = slice(def.timing[1]) { release[key] = c }
        }
        guard !press.isEmpty else { throw SoundPackError.badConfig(configURL) }
        balance(press.map { ($0.key, $0.value) })
        balance(release.map { ($0.key, $0.value) })
        let letters = { (t: [String: AVAudioPCMBuffer]) in t.filter { $0.key.hasPrefix("Key") }.map(\.value) }
        let fp = letters(press).isEmpty ? Array(press.values) : letters(press)
        let fr = letters(release).isEmpty ? Array(release.values) : letters(release)
        return SoundPack(id: id, name: displayNames[id] ?? config.name ?? id, format: sprite.format,
                         press: press, release: release, fallbackPress: fp, fallbackRelease: fr)
    }

    // MARK: Format B — press/release folders (kbsim)

    private static func loadPressRelease(folder: URL, id: String) throws -> SoundPack {
        var format: AVAudioFormat?
        func clip(_ path: String) -> AVAudioPCMBuffer? {
            guard let b = try? decode(folder.appending(path: path), to: format) else { return nil }
            if format == nil { format = b.format }
            return b
        }
        let generic = (0...4).compactMap { clip("press/GENERIC_R\($0).mp3") }
        guard !generic.isEmpty, let format else { throw SoundPackError.missingAudio(folder) }
        var press: [String: AVAudioPCMBuffer] = [:]
        var release: [String: AVAudioPCMBuffer] = [:]
        for (key, file) in [("Space", "SPACE"), ("Enter", "ENTER"), ("NumpadEnter", "ENTER"), ("Backspace", "BACKSPACE")] {
            press[key] = clip("press/\(file).mp3")
            release[key] = clip("release/\(file).mp3")
        }
        let genericRelease = clip("release/GENERIC.mp3").map { [$0] } ?? []
        balance(generic.map { (nil, $0) } + press.map { ($0.key, $0.value) })
        balance(genericRelease.map { (nil, $0) } + release.map { ($0.key, $0.value) })
        return SoundPack(id: id, name: displayNames[id] ?? id, format: format,
                         press: press, release: release, fallbackPress: generic, fallbackRelease: genericRelease)
    }

    // MARK: Loudness

    /// Evens out loudness in place: normal keys to their median level, stabilized keys 2 dB above it.
    /// Recordings vary by up to 14 dB between letters, which makes typing sound uneven.
    private static func balance(_ clips: [(key: String?, buffer: AVAudioPCMBuffer)]) {
        var seen = Set<ObjectIdentifier>()
        let unique = clips.filter { seen.insert(ObjectIdentifier($0.buffer)).inserted }
        let isStabilized = { (key: String?) in key.map(KeyNames.stabilized.contains) ?? false }
        let normal = unique.filter { !isStabilized($0.key) }.map { rms($0.buffer) }.sorted()
        guard !normal.isEmpty else { return }
        let target = normal[normal.count / 2]
        for (key, buffer) in unique {
            let level = rms(buffer), top = peak(buffer)
            guard level > 0, top > 0 else { continue }
            let wanted = isStabilized(key) ? target * 1.26 : target   // 1.26 = +2 dB
            // never clip; at most +12 dB so a near-silent bad slice does not turn into amplified hiss
            scale(buffer, by: min(wanted / level, 0.98 / top, 4))
        }
    }

    private static func samples(_ b: AVAudioPCMBuffer) -> [UnsafeMutableBufferPointer<Float>] {
        (0..<Int(b.format.channelCount)).map { UnsafeMutableBufferPointer(start: b.floatChannelData![$0], count: Int(b.frameLength)) }
    }

    private static func rms(_ b: AVAudioPCMBuffer) -> Float {
        let chs = samples(b)
        let n = chs.reduce(0) { $0 + $1.count }
        guard n > 0 else { return 0 }
        return (chs.reduce(Float(0)) { acc, ch in ch.reduce(acc) { $0 + $1 * $1 } } / Float(n)).squareRoot()
    }

    private static func peak(_ b: AVAudioPCMBuffer) -> Float {
        samples(b).reduce(Float(0)) { acc, ch in ch.reduce(acc) { max($0, abs($1)) } }
    }

    private static func scale(_ b: AVAudioPCMBuffer, by gain: Float) {
        for ch in samples(b) { for i in ch.indices { ch[i] *= gain } }
    }

    // MARK: Audio helpers

    /// Decodes a whole file, converting to `target` when given and different.
    private static func decode(_ url: URL, to target: AVAudioFormat? = nil) throws -> AVAudioPCMBuffer {
        let file = try AVAudioFile(forReading: url)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                            frameCapacity: AVAudioFrameCount(file.length)) else {
            throw SoundPackError.missingAudio(url)
        }
        try file.read(into: buffer)
        guard let target, target != buffer.format else { return buffer }
        guard let converter = AVAudioConverter(from: buffer.format, to: target),
              let out = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: AVAudioFrameCount(
                Double(buffer.frameLength) * target.sampleRate / buffer.format.sampleRate) + 1) else {
            throw SoundPackError.missingAudio(url)
        }
        var fed = false
        var error: NSError?
        converter.convert(to: out, error: &error) { _, status in
            if fed { status.pointee = .endOfStream; return nil }
            fed = true
            status.pointee = .haveData
            return buffer
        }
        if let error { throw error }
        return out
    }

    /// Copies frames [start, end) into a new buffer, clamped to the source length.
    private static func copy(_ src: AVAudioPCMBuffer, from start: AVAudioFramePosition, to end: AVAudioFramePosition) -> AVAudioPCMBuffer? {
        let total = AVAudioFramePosition(src.frameLength)
        let s = max(0, min(start, total)), e = max(s, min(end, total))
        let count = AVAudioFrameCount(e - s)
        guard count > 0, let out = AVAudioPCMBuffer(pcmFormat: src.format, frameCapacity: count),
              let from = src.floatChannelData, let to = out.floatChannelData else { return nil }
        for ch in 0..<Int(src.format.channelCount) {
            (to[ch]).update(from: from[ch].advanced(by: Int(s)), count: Int(count))
        }
        out.frameLength = count
        return out
    }
}
