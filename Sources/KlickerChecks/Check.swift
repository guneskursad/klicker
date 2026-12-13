import Foundation

// Plain assert-style checks: Swift Testing macros fail to load nondeterministically with the
// Command Line Tools 6.4.2 build system, so checks run as an executable: `swift run KlickerChecks`.
nonisolated(unsafe) var failures = 0

func check(_ condition: Bool, _ message: String = "", line: Int = #line, file: String = #fileID) {
    if !condition {
        failures += 1
        print("  FAIL \(file):\(line) \(message)")
    }
}

let soundsDir = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .appending(path: "sounds")
