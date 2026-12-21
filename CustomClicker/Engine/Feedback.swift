import UIKit
import AVFoundation
import AudioToolbox

final class HapticEngine {
    private var impact: [HapticStyle: UIImpactFeedbackGenerator] = [:]
    private let notify = UINotificationFeedbackGenerator()
    private var lastClick: CFTimeInterval = 0

    private func generator(_ style: HapticStyle) -> UIImpactFeedbackGenerator {
        if let g = impact[style] { return g }
        let s: UIImpactFeedbackGenerator.FeedbackStyle
        switch style {
        case .light: s = .light
        case .medium: s = .medium
        case .heavy: s = .heavy
        case .soft: s = .soft
        case .rigid: s = .rigid
        }
        let g = UIImpactFeedbackGenerator(style: s)
        g.prepare()
        impact[style] = g
        return g
    }

    func click(_ f: FeedbackConfig, crit: Bool) {
        guard f.haptics else { return }
        let now = CACurrentMediaTime()
        guard now - lastClick > 0.02 else { return }
        lastClick = now
        if crit {
            generator(.heavy).impactOccurred(intensity: 1)
        } else {
            generator(f.clickHaptic).impactOccurred(intensity: CGFloat(f.hapticIntensity))
        }
    }

    func purchase(_ f: FeedbackConfig) {
        guard f.haptics, f.purchaseHaptic else { return }
        generator(.medium).impactOccurred(intensity: 0.8)
    }

    func success(_ f: FeedbackConfig) {
        guard f.haptics else { return }
        notify.notificationOccurred(.success)
    }

    func error(_ f: FeedbackConfig) {
        guard f.haptics else { return }
        notify.notificationOccurred(.warning)
    }

    func tap() {
        generator(.light).impactOccurred(intensity: 0.5)
    }
}

final class SoundEngine {
    struct SoundOption: Identifiable {
        let id: Int
        let name: String
    }

    static let systemSounds: [SoundOption] = [
        SoundOption(id: 1104, name: "Tock"),
        SoundOption(id: 1103, name: "Tink"),
        SoundOption(id: 1105, name: "Tap"),
        SoundOption(id: 1306, name: "Key"),
        SoundOption(id: 1057, name: "Pin"),
        SoundOption(id: 1100, name: "Lock"),
        SoundOption(id: 1016, name: "Chirp"),
        SoundOption(id: 1022, name: "Calypso"),
        SoundOption(id: 1025, name: "Fanfare"),
        SoundOption(id: 1003, name: "Ding"),
        SoundOption(id: 1001, name: "Swish"),
        SoundOption(id: 1335, name: "Bell")
    ]

    static var folder: URL {
        let url = Persist.documents.appendingPathComponent("sounds", isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    private var pools: [String: [AVAudioPlayer]] = [:]
    private var poolIndex: [String: Int] = [:]
    private var sessionReady = false

    private func prepareSession() {
        guard !sessionReady else { return }
        sessionReady = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func playClick(_ f: FeedbackConfig) {
        guard f.sound else { return }
        if f.useCustomClickSound, let file = f.customClickSound {
            playFile(file, volume: f.volume)
        } else {
            AudioServicesPlaySystemSound(SystemSoundID(f.clickSoundID))
        }
    }

    func playPurchase(_ f: FeedbackConfig) {
        guard f.sound else { return }
        if f.useCustomPurchaseSound, let file = f.customPurchaseSound {
            playFile(file, volume: f.volume)
        } else {
            AudioServicesPlaySystemSound(SystemSoundID(f.purchaseSoundID))
        }
    }

    func preview(systemID: Int) {
        AudioServicesPlaySystemSound(SystemSoundID(systemID))
    }

    func playFile(_ name: String, volume: Double) {
        prepareSession()
        if pools[name] == nil {
            let url = Self.folder.appendingPathComponent(name)
            var list: [AVAudioPlayer] = []
            for _ in 0..<6 {
                if let p = try? AVAudioPlayer(contentsOf: url) {
                    p.prepareToPlay()
                    list.append(p)
                }
            }
            pools[name] = list
        }
        guard let list = pools[name], !list.isEmpty else { return }
        let i = (poolIndex[name] ?? 0) % list.count
        poolIndex[name] = i + 1
        let p = list[i]
        p.volume = Float(volume)
        p.currentTime = 0
        p.play()
    }

    static func importSound(from url: URL) -> String? {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let ext = url.pathExtension.isEmpty ? "m4a" : url.pathExtension
        let name = UUID().uuidString + "." + ext
        do {
            try FileManager.default.copyItem(at: url, to: folder.appendingPathComponent(name))
            return name
        } catch {
            return nil
        }
    }

    func invalidate(_ name: String?) {
        guard let name else { return }
        pools[name] = nil
    }
}
