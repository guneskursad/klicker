import AVFoundation
import Foundation

/// Plays pack clips through a small pool of player nodes. Call from the main thread.
public final class SoundEngine: @unchecked Sendable {
    private let engine: AVAudioEngine
    private var players: [AVAudioPlayerNode] = []
    private var pitches: [AVAudioUnitVarispeed] = []
    private var nextPlayer = 0
    private var pack: SoundPack?
    private var observer: NSObjectProtocol?
    private var lastPlay = Date.distantPast

    public var isRunning: Bool { engine.isRunning }

    // Applied per player: mainMixerNode.outputVolume is ignored in offline manual rendering.
    public var volume: Float = 1 {
        didSet { for player in players { player.volume = volume } }
    }

    public init(engine: AVAudioEngine = AVAudioEngine()) {
        self.engine = engine
        for _ in 0..<16 {
            let player = AVAudioPlayerNode()
            let pitch = AVAudioUnitVarispeed()
            engine.attach(player)
            engine.attach(pitch)
            players.append(player)
            pitches.append(pitch)
        }
        // Output device changed (headphones in/out): the engine stops, so reconnect and restart.
        observer = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            guard let self, let pack = self.pack else { return }
            try? self.setPack(pack)
        }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    public func setPack(_ pack: SoundPack) throws {
        self.pack = pack
        // Varispeed units reject a format change while running (-10868), so rewire a stopped engine.
        engine.stop()
        for (player, pitch) in zip(players, pitches) {
            player.stop()
            engine.disconnectNodeOutput(player)
            engine.disconnectNodeOutput(pitch)
            engine.connect(player, to: pitch, format: pack.format)
            engine.connect(pitch, to: engine.mainMixerNode, format: pack.format)
            player.volume = volume
        }
        engine.prepare()
        try engine.start()
    }

    public func play(keyName: String?, down: Bool, now: Date = Date()) {
        guard let clip = pack?.clip(for: keyName, down: down) else { return }
        if !engine.isRunning {
            engine.prepare()
            do { try engine.start() } catch { return }
        }
        lastPlay = now
        let player = players[nextPlayer]
        pitches[nextPlayer].rate = Self.playbackRate(for: keyName)
        nextPlayer = (nextPlayer + 1) % players.count
        player.scheduleBuffer(clip, at: nil, options: .interrupts)
        if !player.isPlaying { player.play() }
    }

    /// Stabilized keys play 6% lower (deeper); other keys vary ±2% so repeats do not sound mechanical.
    public static func playbackRate(for keyName: String?) -> Float {
        if let keyName, KeyNames.stabilized.contains(keyName) { return 0.94 }
        return Float.random(in: 0.98...1.02)
    }

    /// A running engine keeps the audio device awake and blocks idle sleep, so stop it when unused.
    public func stopIfIdle(after seconds: TimeInterval, now: Date = Date()) {
        guard engine.isRunning, now.timeIntervalSince(lastPlay) > seconds else { return }
        for player in players { player.stop() }
        engine.stop()
    }
}
