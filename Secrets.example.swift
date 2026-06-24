import Foundation

/// Example secrets template. Copy this file to Secrets.swift and fill in your keys.
/// Secrets.swift is in .gitignore and will NOT be committed.
enum Secrets {
    static let azureTTSKey = "YOUR_AZURE_TTS_KEY"
    static let azureEndpoint = "https://eastus.tts.speech.microsoft.com/cognitiveservices/v1"
    static let openAIKey = "YOUR_OPENAI_API_KEY"
}
