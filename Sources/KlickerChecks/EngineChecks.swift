import AVFoundation
import Foundation
import KlickerCore

private func offlineEngine() throws -> AVAudioEngine {
    let engine = AVAudioEngine()
    let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
    try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
    return engine
}

/// Renders `seconds` of output and returns the peak absolute sample.
private func renderPeak(_ engine: AVAudioEngine, seconds: Double) throws -> Float {
    let buffer = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat, frameCapacity: 4096)!
    var peak: Float = 0
    var left = AVAudioFrameCount(seconds * engine.manualRenderingFormat.sampleRate)
    while left > 0 {
        let n = min(left, 4096)
        _ = try engine.renderOffline(n, to: buffer)
        for ch in 0..<Int(buffer.format.channelCount) {
            let data = buffer.floatChannelData![ch]
            for i in 0..<Int(buffer.frameLength) { peak = max(peak, abs(data[i])) }
        }
        left -= n
    }
    return peak
}

private func pack(_ id: String) throws -> SoundPack {
    try SoundPack.load(folder: soundsDir.appending(path: id))
}

func pressProducesSound() throws {
    let e = try offlineEngine()
    let s = SoundEngine(engine: e)
    try s.setPack(pack("clicky-classic"))
    s.play(keyName: "KeyA", down: true)
    check(try renderPeak(e, seconds: 0.2) > 0.001)
}

func volumeZeroIsSilent() throws {
    let e = try offlineEngine()
    let s = SoundEngine(engine: e)
    try s.setPack(pack("clicky-classic"))
    s.volume = 0
    s.play(keyName: "KeyA", down: true)
    let peak = try renderPeak(e, seconds: 0.2); check(peak == 0, "peak \(peak)")
}

func switchStereoToMono() throws {
    let e = try offlineEngine()
    let s = SoundEngine(engine: e)
    try s.setPack(pack("clicky-classic"))
    s.play(keyName: "KeyA", down: true)
    _ = try renderPeak(e, seconds: 0.05)
    try s.setPack(pack("thock-dome"))
    s.play(keyName: "Space", down: true)
    check(try renderPeak(e, seconds: 0.2) > 0.001)
}

func burstOf40() throws {
    let e = try offlineEngine()
    let s = SoundEngine(engine: e)
    try s.setPack(pack("tactile-bump"))
    for _ in 0..<40 { s.play(keyName: "KeyA", down: true) }
    check(try renderPeak(e, seconds: 0.5) > 0.001)
}

func idleEngineStopsAndRestarts() throws {
    let e = try offlineEngine()
    let s = SoundEngine(engine: e)
    try s.setPack(pack("clicky-classic"))
    let t0 = Date()
    s.play(keyName: "KeyA", down: true, now: t0)
    s.stopIfIdle(after: 30, now: t0.addingTimeInterval(10))
    check(s.isRunning, "must keep running before idle timeout")
    s.stopIfIdle(after: 30, now: t0.addingTimeInterval(31))
    check(!s.isRunning, "must stop after idle timeout (releases the sleep assertion)")
    s.play(keyName: "KeyA", down: true, now: t0.addingTimeInterval(40))
    check(s.isRunning, "next key restarts the engine")
    check(try renderPeak(e, seconds: 0.2) > 0.001, "sound after restart")
}
