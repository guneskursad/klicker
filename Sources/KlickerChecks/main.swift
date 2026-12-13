import Foundation

let all: [(String, () throws -> Void)] = [
    ("coreKeys", coreKeys),
    ("lettersAndDigitsExistInBluePack", lettersAndDigitsExistInBluePack),
    ("autorepeatIsSkipped", autorepeatIsSkipped),
    ("modifierPressThenRelease", modifierPressThenRelease),
    ("capsLockPressOnly", capsLockPressOnly),
    ("packLoads", packLoads),
    ("spriteClipLength", spriteClipLength),
    ("unknownKeyUsesFallback", unknownKeyUsesFallback),
    ("loadAllOrderAndNames", loadAllOrderAndNames),
    ("loadAllSkipsBrokenFolder", loadAllSkipsBrokenFolder),
    ("pressProducesSound", pressProducesSound),
    ("volumeZeroIsSilent", volumeZeroIsSilent),
    ("switchStereoToMono", switchStereoToMono),
    ("burstOf40", burstOf40),
    ("idleEngineStopsAndRestarts", idleEngineStopsAndRestarts),
    ("mediaKeysDecode", mediaKeysDecode),
    ("lettersHaveEvenLoudness", lettersHaveEvenLoudness),
    ("stabilizerKeysStandOut", stabilizerKeysStandOut),
    ("stabilizerKeysPlayLower", stabilizerKeysPlayLower),
]

for (name, run) in all {
    let before = failures
    do { try run() } catch { failures += 1; print("  FAIL threw \(error)") }
    print(failures == before ? "ok   \(name)" : "FAIL \(name)")
}
print(failures == 0 ? "ALL \(all.count) CHECKS PASSED" : "\(failures) FAILURE(S)")
exit(failures == 0 ? 0 : 1)
