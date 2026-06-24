import Foundation

struct ClipItem: Identifiable, Codable, Hashable {
    let id: UUID
    let originalText: String
    var translatedText: String?
    var note: String?
    var audioFileName: String?
    var voice: String
    var language: String
    let createdAt: Date
    var status: ClipStatus

    init(
        id: UUID = UUID(),
        originalText: String,
        translatedText: String? = nil,
        note: String? = nil,
        audioFileName: String? = nil,
        voice: String = "pt-BR-AntonioNeural",
        language: String = "pt-BR",
        createdAt: Date = Date(),
        status: ClipStatus = .pending
    ) {
        self.id = id
        self.originalText = originalText
        self.translatedText = translatedText
        self.note = note
        self.audioFileName = audioFileName
        self.voice = voice
        self.language = language
        self.createdAt = createdAt
        self.status = status
    }

    var displayTitle: String {
        let firstLine = originalText.components(separatedBy: .newlines).first ?? originalText
        return String(firstLine.prefix(60))
    }

    var audioURL: URL? {
        guard let audioFileName else { return nil }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("VoiceStash", isDirectory: true)
            .appendingPathComponent("audio", isDirectory: true)
            .appendingPathComponent(audioFileName)
    }
}

enum ClipStatus: String, Codable {
    case pending
    case translating
    case synthesizing
    case ready
    case error

    var label: String {
        switch self {
        case .pending: return "Pendente"
        case .translating: return "Traduzindo..."
        case .synthesizing: return "Sintetizando..."
        case .ready: return "Pronto"
        case .error: return "Erro"
        }
    }
}


