import AppKit
import KlickerCore
import ServiceManagement
import SwiftUI

@main
struct KlickerApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        MenuBarExtra("Klicker", systemImage: "keyboard") {
            MenuView(state: state)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppState: ObservableObject {
    let packs: [SoundPack]
    @Published var hasPermission = false
    @Published var selected: String {
        didSet {
            defaults.set(selected, forKey: "selectedPack")
            applyPack()
            engine.play(keyName: "Space", down: true)
        }
    }
    @Published var volume: Double {
        didSet {
            defaults.set(volume, forKey: "volume")
            engine.volume = Float(volume)
        }
    }
    @Published var language: String {
        didSet { defaults.set(language, forKey: "language") }
    }
    @Published var enabled: Bool {
        didSet {
            defaults.set(enabled, forKey: "enabled")
            if !enabled { engine.stopIfIdle(after: -1) }
        }
    }

    /// Read from the system, not UserDefaults: the user can also change it in System Settings > Login Items.
    @Published var launchAtLogin = SMAppService.mainApp.status == .enabled

    private let defaults = UserDefaults.standard
    private let engine = SoundEngine()
    private var tap: KeyTap?
    private var retry: Timer?
    private var idle: Timer?
    private var debug: Timer?
    private var keyEvents = 0

    init() {
        defaults.register(defaults: ["selectedPack": "clicky-classic", "volume": 0.6, "enabled": true, "language": "en"])
        let bundled = Bundle.main.resourceURL?.appending(path: "sounds")
        let dir = bundled.flatMap { FileManager.default.fileExists(atPath: $0.path) ? $0 : nil }
            ?? URL(filePath: FileManager.default.currentDirectoryPath).appending(path: "sounds")
        packs = SoundPack.loadAll(in: dir)
        // Saved ids from before the neutral rename map to their new folder; unknown ids fall back to the first pack.
        let legacy = ["cherrymx-blue-pbt": "clicky-classic", "cherrymx-red-abs": "linear-classic",
                      "topre-purple-hybrid-pbt": "thock-dome", "holy-panda": "tactile-bump", "nk-cream": "linear-smooth"]
        let saved = defaults.string(forKey: "selectedPack") ?? "clicky-classic"
        let wanted = legacy[saved] ?? saved
        selected = packs.contains { $0.id == wanted } ? wanted : (packs.first?.id ?? wanted)
        volume = defaults.double(forKey: "volume")
        enabled = defaults.bool(forKey: "enabled")
        language = defaults.string(forKey: "language") == "tr" ? "tr" : "en"
        engine.volume = Float(volume)
        applyPack()
        // KLICKER_SNAPSHOT=<png path>: draw the menu off screen for docs, then quit. Asks for no permission.
        if let path = ProcessInfo.processInfo.environment["KLICKER_SNAPSHOT"] {
            hasPermission = true
            DispatchQueue.main.async { [self] in Self.snapshot(MenuView(state: self), to: path) }
            return
        }

        let tap = KeyTap { [weak self] keyCode, down in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.keyEvents += 1
                guard self.enabled else { return }
                self.engine.play(keyName: KeyNames.name(for: keyCode), down: down)
            }
        }
        self.tap = tap
        // Stop audio after 30 s without typing so the Mac can idle-sleep; the next key restarts it.
        idle = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.engine.stopIfIdle(after: 30) }
        }
        hasPermission = tap.start()
        // KLICKER_DEBUG=1: print counters only (never key codes) to diagnose "no sound".
        if ProcessInfo.processInfo.environment["KLICKER_DEBUG"] != nil {
            debug = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    FileHandle.standardError.write(Data("klicker-debug packs=\(self.packs.count) pack=\(self.selected) tap=\(self.hasPermission) preflight=\(CGPreflightListenEventAccess()) keyEvents=\(self.keyEvents) engineRunning=\(self.engine.isRunning) enabled=\(self.enabled) volume=\(self.volume)\n".utf8))
                }
            }
        }
        if !hasPermission {
            CGRequestListenEventAccess()
            retry = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, self.tap?.start() == true else { return }
                    self.hasPermission = true
                    self.retry?.invalidate()
                    self.retry = nil
                }
            }
        }
    }

    private func applyPack() {
        guard let pack = packs.first(where: { $0.id == selected }) ?? packs.first else { return }
        do { try engine.setPack(pack) } catch {
            FileHandle.standardError.write(Data("klicker: audio start failed: \(error)\n".utf8))
        }
    }

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            FileHandle.standardError.write(Data("klicker: launch at login failed: \(error)\n".utf8))
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    /// macOS may only see a new Input Monitoring grant after the app restarts.
    func relaunch() {
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: config) { _, _ in
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }

    private static func snapshot(_ view: MenuView, to path: String) {
        let host = NSHostingView(rootView: view.background(Color(nsColor: .windowBackgroundColor)))
        host.frame.size = host.fittingSize
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
            host.cacheDisplay(in: host.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(filePath: path))
        }
        NSApp.terminate(nil)
    }

    func openSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!)
    }
}

struct MenuView: View {
    @ObservedObject var state: AppState

    private func t(_ en: String, _ tr: String) -> String { state.language == "tr" ? tr : en }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Klicker").font(.headline)
                Spacer()
                Picker("", selection: $state.language) {
                    Text("EN").tag("en")
                    Text("TR").tag("tr")
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            if !state.hasPermission {
                Label(t("Input Monitoring permission needed", "Input Monitoring izni gerekli"), systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(t("Turn on Klicker in System Settings > Input Monitoring, then relaunch.",
                       "System Settings > Input Monitoring içinde Klicker'ı aç, sonra yeniden başlat."))
                    .font(.caption)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button(t("Open Settings", "Ayarları aç")) { state.openSettings() }
                    Button(t("Relaunch", "Yeniden başlat")) { state.relaunch() }
                }
            }
            Divider()
            if state.packs.isEmpty {
                Text(t("No sound packs found", "Ses paketi bulunamadı")).foregroundStyle(.secondary)
            }
            ForEach(state.packs, id: \.id) { pack in
                Button {
                    state.selected = pack.id
                } label: {
                    HStack {
                        Image(systemName: "checkmark").opacity(state.selected == pack.id ? 1 : 0)
                        Text(pack.name)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Divider()
            HStack {
                Text(t("Volume", "Ses"))
                Slider(value: $state.volume, in: 0...1)
            }
            Toggle(t("On", "Açık"), isOn: $state.enabled)
            Toggle(t("Open at login", "Girişte aç"), isOn: Binding(get: { state.launchAtLogin }, set: { state.setLaunchAtLogin($0) }))
            Divider()
            Text(t("Sounds", "Sesler") + ": Mechvibes (CC BY 4.0), kbsim (MIT), Freesound (CC0), Klicker")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button(t("Quit", "Çıkış")) { NSApp.terminate(nil) }
        }
        .padding(12)
        .frame(width: 240)
    }
}
