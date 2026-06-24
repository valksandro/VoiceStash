import Foundation
import Combine

@MainActor
final class AppSettings: ObservableObject {
    @Published var autoCapture: Bool = true
    @Published var defaultVoice: String = "en-US-AndrewMultilingualNeural"
    @Published var playbackRate: Float = 1.0
    @Published var openAIKey: String = Secrets.openAIKey

    private let defaults = UserDefaults.standard
    private let keyVoice = "defaultVoice"
    private let keyRate = "playbackRate"
    private let keyAuto = "autoCapture"
    private let keyOAKey = "openAIKey"

    init() {
        if let v = defaults.string(forKey: keyVoice) { defaultVoice = v }
        playbackRate = defaults.float(forKey: keyRate)
        if playbackRate == 0 { playbackRate = 1.0 }
        autoCapture = defaults.object(forKey: keyAuto) as? Bool ?? true
        if let k = defaults.string(forKey: keyOAKey) { openAIKey = k }
    }

    func save() {
        defaults.set(defaultVoice, forKey: keyVoice)
        defaults.set(playbackRate, forKey: keyRate)
        defaults.set(autoCapture, forKey: keyAuto)
        defaults.set(openAIKey, forKey: keyOAKey)
    }
}
