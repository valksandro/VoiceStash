import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        Form {
            Section("Geral") {
                Toggle("Captura automática da área de transferência", isOn: $settings.autoCapture)
                    .onChange(of: settings.autoCapture) { _, _ in settings.save() }
            }

            Section("Voz Padrão") {
                Picker("Voz", selection: $settings.defaultVoice) {
                    ForEach(VoiceOptions.all, id: \.shortName) { v in
                        Text(v.name).tag(v.shortName)
                    }
                }
                .onChange(of: settings.defaultVoice) { _, _ in settings.save() }
            }

            Section("Velocidade") {
                HStack {
                    Slider(value: $settings.playbackRate, in: 0.5...2.0, step: 0.25)
                    Text(String(format: "%.2fx", settings.playbackRate))
                        .monospacedDigit()
                }
                .onChange(of: settings.playbackRate) { _, _ in settings.save() }
            }

            Section("OpenAI API") {
                SecureField("API Key", text: $settings.openAIKey)
                    .onChange(of: settings.openAIKey) { _, _ in settings.save() }
                Text("Necessária para tradução automática. Sem chave, o texto original é usado.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding(20)
        .frame(width: 450, height: 400)
    }
}

struct VoiceOption {
    let name: String
    let shortName: String
}

enum VoiceOptions {
    static let all: [VoiceOption] = [
        VoiceOption(name: "Francisca", shortName: "pt-BR-FranciscaNeural"),
        VoiceOption(name: "Antonio", shortName: "pt-BR-AntonioNeural"),
        VoiceOption(name: "Thalita", shortName: "pt-BR-ThalitaNeural"),
        VoiceOption(name: "Brenda", shortName: "pt-BR-BrendaNeural"),
        VoiceOption(name: "Donato", shortName: "pt-BR-DonatoNeural"),
        VoiceOption(name: "Elza", shortName: "pt-BR-ElzaNeural"),
        VoiceOption(name: "Fabio", shortName: "pt-BR-FabioNeural"),
        VoiceOption(name: "Giovanna", shortName: "pt-BR-GiovannaNeural"),
        VoiceOption(name: "Humberto", shortName: "pt-BR-HumbertoNeural"),
        VoiceOption(name: "Julio", shortName: "pt-BR-JulioNeural"),
        VoiceOption(name: "Leila", shortName: "pt-BR-LeilaNeural"),
        VoiceOption(name: "Leticia", shortName: "pt-BR-LeticiaNeural"),
        VoiceOption(name: "Manuela", shortName: "pt-BR-ManuelaNeural"),
        VoiceOption(name: "Nicolau", shortName: "pt-BR-NicolauNeural"),
        VoiceOption(name: "Valerio", shortName: "pt-BR-ValerioNeural"),
        VoiceOption(name: "Yara", shortName: "pt-BR-YaraNeural"),
        VoiceOption(name: "Andrew (EN)", shortName: "en-US-AndrewMultilingualNeural"),
        VoiceOption(name: "Macerio", shortName: "pt-BR-MacerioMultilingualNeural"),
        VoiceOption(name: "Thalita Multi", shortName: "pt-BR-ThalitaMultilingualNeural"),
    ]
}
