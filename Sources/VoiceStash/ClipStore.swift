import Foundation
import Combine
import AppKit

@MainActor
final class ClipStore: ObservableObject {
    @Published var clips: [ClipItem] = []
    @Published var lastClipboardText: String = ""

    private let storageURL: URL
    private let audioDir: URL
    private var clipboardTimer: Timer?

    // API keys from Secrets.swift (not committed to git)
    private let azureKey = Secrets.azureTTSKey
    private let azureEndpoint = Secrets.azureEndpoint
    private let openAIKey = Secrets.openAIKey

    let availableVoices: [(name: String, shortName: String)] = [
        ("Francisca", "pt-BR-FranciscaNeural"),
        ("Antonio", "pt-BR-AntonioNeural"),
        ("Thalita", "pt-BR-ThalitaNeural"),
        ("Brenda", "pt-BR-BrendaNeural"),
        ("Donato", "pt-BR-DonatoNeural"),
        ("Elza", "pt-BR-ElzaNeural"),
        ("Fabio", "pt-BR-FabioNeural"),
        ("Giovanna", "pt-BR-GiovannaNeural"),
        ("Humberto", "pt-BR-HumbertoNeural"),
        ("Julio", "pt-BR-JulioNeural"),
        ("Leila", "pt-BR-LeilaNeural"),
        ("Leticia", "pt-BR-LeticiaNeural"),
        ("Manuela", "pt-BR-ManuelaNeural"),
        ("Nicolau", "pt-BR-NicolauNeural"),
        ("Valerio", "pt-BR-ValerioNeural"),
        ("Yara", "pt-BR-YaraNeural"),
        ("Andrew (EN)", "en-US-AndrewMultilingualNeural"),
        ("Macerio", "pt-BR-MacerioMultilingualNeural"),
        ("Thalita Multi", "pt-BR-ThalitaMultilingualNeural"),
    ]

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("VoiceStash", isDirectory: true)
        self.storageURL = appSupport.appendingPathComponent("clips.json")
        self.audioDir = appSupport.appendingPathComponent("audio", isDirectory: true)
        try? FileManager.default.createDirectory(at: audioDir, withIntermediateDirectories: true)
        loadClips()
    }

    // MARK: - Persistence

    func loadClips() {
        guard let data = try? Data(contentsOf: storageURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([ClipItem].self, from: data) {
            clips = decoded.sorted { $0.createdAt > $1.createdAt }
        }
    }

    func saveClips() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        if let data = try? encoder.encode(clips) {
            try? data.write(to: storageURL)
        }
    }

    // MARK: - Clipboard Monitoring

    func startClipboardMonitor() {
        clipboardTimer?.invalidate()
        clipboardTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkClipboard()
            }
        }
        RunLoop.main.add(clipboardTimer!, forMode: .common)
    }

    func stopClipboardMonitor() {
        clipboardTimer?.invalidate()
        clipboardTimer = nil
    }

    private func checkClipboard() {
        guard let pbString = NSPasteboard.general.string(forType: .string),
              !pbString.isEmpty,
              pbString != lastClipboardText else { return }

        // Ignore if already exists
        guard !clips.contains(where: { $0.originalText == pbString }) else { return }

        lastClipboardText = pbString
        addClip(text: pbString)
    }

    // MARK: - Add & Process

    func addClip(text: String, voice: String = "en-US-AndrewMultilingualNeural") {
        let clip = ClipItem(originalText: text, voice: voice, language: "pt-BR", status: .pending)
        clips.insert(clip, at: 0)
        saveClips()
        Task { await processClip(clip.id) }
    }

    func addClipManually(text: String) {
        addClip(text: text)
    }

    // MARK: - Pipeline: Translate → Synthesize

    func processClip(_ id: UUID) async {
        guard let idx = clips.firstIndex(where: { $0.id == id }) else { return }

        // Phase 1: Translate (if not already Portuguese)
        clips[idx].status = .translating
        saveClips()

        let original = clips[idx].originalText
        // Input is always English — always translate to pt-BR
        let translated = await translateText(original) ?? original
        clips[idx].translatedText = translated
        saveClips()

        // Phase 1.5: Generate vocabulary note
        if let vocabNote = await generateVocabularyNote(original) {
            clips[idx].note = vocabNote
            saveClips()
        }

        // Phase 2: Synthesize audio
        clips[idx].status = .synthesizing
        saveClips()

        // Audio is always from the original English text with Andrew's voice
        let textForTTS = original
        let voice = clips[idx].voice
        let audioFileName = "\(id.uuidString).mp3"

        do {
            let audioData = try await synthesizeTTS(text: textForTTS, voice: voice)
            let audioURL = audioDir.appendingPathComponent(audioFileName)
            try audioData.write(to: audioURL)

            clips[idx].audioFileName = audioFileName
            clips[idx].status = .ready
            saveClips()
        } catch {
            clips[idx].status = .error
            saveClips()
            print("TTS error: \(error)")
        }
    }

    // MARK: - Vocabulary Analysis (OpenAI)

    private func generateVocabularyNote(_ text: String) async -> String? {
        guard !openAIKey.isEmpty else { return nil }

        let urlString = "https://api.openai.com/v1/chat/completions"
        guard let url = URL(string: urlString) else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(openAIKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let prompt = """
        Analyze this English sentence and identify the 1-3 most important or interesting words/phrases (idioms, phrasal verbs, slang, or less common vocabulary — skip basic words like "the", "is", "go"):

        "\(text)"

        For EACH word/phrase, provide in this EXACT format:

        📌 WORD/PHRASE (translation in pt-BR)
          EN synonyms: synonym1, synonym2, synonym3
          PT synonyms: sinonimo1, sinonimo2, sinonimo3
          🇬🇧 "example sentence in English using the word"
          🇧🇷 "exemplo de frase em português usando a palavra"

        Separate each word with a blank line. Keep it concise but useful for a Brazilian learning English.
        """

        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let choices = json["choices"] as? [[String: Any]],
               let message = choices.first?["message"] as? [String: Any],
               let content = message["content"] as? String {
                return content.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        } catch {
            print("Vocabulary analysis error: \(error)")
        }
        return nil
    }

    // MARK: - Translation (OpenAI)

    private func translateText(_ text: String) async -> String? {
        // Input is always English — always attempt translation
        guard !openAIKey.isEmpty else {
            print("⚠️ OPENAI_API_KEY not set — skipping translation")
            return nil
        }

        let urlString = "https://api.openai.com/v1/chat/completions"
        guard let url = URL(string: urlString) else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(openAIKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                ["role": "user", "content": "Translate the following text to Portuguese (Brazil). Return ONLY the translation, no notes or explanations:\n\n\(text)"]
            ]
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let choices = json["choices"] as? [[String: Any]],
               let message = choices.first?["message"] as? [String: Any],
               let content = message["content"] as? String {
                return content.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        } catch {
            print("Translation error: \(error)")
        }
        return nil
    }

    // MARK: - Azure TTS

    private func synthesizeTTS(text: String, voice: String) async throws -> Data {
        guard let url = URL(string: azureEndpoint) else {
            throw URLError(.badURL)
        }

        let escapedText = text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")

        let lang = voice.hasPrefix("en-US") ? "en-US" : "pt-BR"
        let ssml = """
        <speak version='1.0' xml:lang='\(lang)'>
          <voice xml:lang='\(lang)' name='\(voice)'>
            \(escapedText)
          </voice>
        </speak>
        """

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(azureKey, forHTTPHeaderField: "Ocp-Apim-Subscription-Key")
        request.setValue("application/ssml+xml", forHTTPHeaderField: "Content-Type")
        request.setValue("audio-16khz-128kbitrate-mono-mp3", forHTTPHeaderField: "X-Microsoft-OutputFormat")
        request.setValue("VoiceStash", forHTTPHeaderField: "User-Agent")
        request.httpBody = ssml.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    // MARK: - Delete

    func deleteClip(_ id: UUID) {
        if let idx = clips.firstIndex(where: { $0.id == id }) {
            if let audioFile = clips[idx].audioFileName {
                let url = audioDir.appendingPathComponent(audioFile)
                try? FileManager.default.removeItem(at: url)
            }
            clips.remove(at: idx)
            saveClips()
        }
    }

    func updateNote(_ id: UUID, note: String) {
        if let idx = clips.firstIndex(where: { $0.id == id }) {
            clips[idx].note = note
            saveClips()
        }
    }

    func clearAll() {
        for clip in clips {
            if let audioFile = clip.audioFileName {
                let url = audioDir.appendingPathComponent(audioFile)
                try? FileManager.default.removeItem(at: url)
            }
        }
        clips.removeAll()
        saveClips()
        lastClipboardText = ""
    }
}
