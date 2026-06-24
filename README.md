# VoiceStash

macOS app that captures clipboard text (English), translates to pt-BR, synthesizes speech, and catalogs everything with vocabulary notes.

## Features

- **Auto clipboard capture** — detects any copied text automatically
- **Translation** — English to Portuguese (Brazil) via OpenAI gpt-4o-mini
- **Text-to-speech** — Azure Neural TTS (default voice: en-US-AndrewMultilingualNeural)
- **Vocabulary notes** — auto-generated per sentence with synonyms (EN/PT) and example sentences
- **Audio catalog** — every clip stored with original text, translation, note, and audio
- **Player** — play/pause, seek, speed control (0.5x-2.0x)
- **Persistent** — JSON storage in ~/Library/Application Support/VoiceStash/

## Setup

1. Copy `Sources/VoiceStash/Secrets.example.swift` to `Sources/VoiceStash/Secrets.swift`
2. Fill in your Azure TTS key and OpenAI API key
3. Build and run:

```bash
swift build -c release
.build/release/VoiceStash
```

## Requirements

- macOS 14+ (Sonoma)
- Swift 5.9+
- Azure Speech Services API key
- OpenAI API key

## Architecture

- `VoiceStashApp.swift` — App entry, menu bar extra
- `ContentView.swift` — Main UI with clip cards, player, search
- `ClipStore.swift` — Clipboard monitor, translation + TTS pipeline, persistence
- `AudioPlayerService.swift` — AVAudioPlayer wrapper with seek/speed
- `AppSettings.swift` — UserDefaults-backed settings
- `Models.swift` — ClipItem and ClipStatus data models
- `Secrets.swift` — API keys (gitignored)
