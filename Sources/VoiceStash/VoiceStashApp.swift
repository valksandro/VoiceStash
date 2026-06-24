import SwiftUI

@main
struct VoiceStashApp: App {
    @StateObject private var store = ClipStore()
    @StateObject private var audioPlayer = AudioPlayerService()
    @StateObject private var settings = AppSettings()

    var body: some Scene {
        MenuBarExtra("VoiceStash", systemImage: "waveform.circle.fill") {
            ContentView()
                .environmentObject(store)
                .environmentObject(audioPlayer)
                .environmentObject(settings)
                .frame(minWidth: 680, minHeight: 520)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(settings)
        }
    }
}
