import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: ClipStore
    @EnvironmentObject var audioPlayer: AudioPlayerService
    @EnvironmentObject var settings: AppSettings

    @State private var searchText = ""
    @State private var selectedClipId: UUID?
    @State private var manualText = ""

    var filteredClips: [ClipItem] {
        if searchText.isEmpty { return store.clips }
        return store.clips.filter {
            $0.originalText.localizedCaseInsensitiveContains(searchText) ||
            ($0.translatedText ?? "").localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerBar

            Divider()

            // Search + Manual Add
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Buscar...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
            }
            .padding(10)
            .background(Color(nsColor: .controlBackgroundColor))
            .padding(.horizontal, 12)
            .padding(.top, 8)

            // Clip List
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(filteredClips) { clip in
                        ClipCardView(clip: clip)
                            .environmentObject(store)
                            .environmentObject(audioPlayer)
                            .onTapGesture {
                                selectedClipId = clip.id
                            }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }

            Divider()

            // Manual Input
            manualInputBar
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            if settings.autoCapture { store.startClipboardMonitor() }
        }
        .onDisappear {
            store.stopClipboardMonitor()
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            // Animated mic icon
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.purple.opacity(0.8), Color.indigo.opacity(0.6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 32, height: 32)
                Image(systemName: "waveform.circle.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text("VoiceStash")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                Text("\(store.clips.count) itens catalogados")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Auto-capture toggle
            Toggle("", isOn: Binding(
                get: { settings.autoCapture },
                set: { newValue in
                    settings.autoCapture = newValue
                    settings.save()
                    if newValue { store.startClipboardMonitor() } else { store.stopClipboardMonitor() }
                }
            ))
            .toggleStyle(.switch)
            .controlSize(.mini)
            .labelsHidden()
            .help("Captura automática da área de transferência")

            Text("Auto")
                .font(.system(size: 10))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Manual Input

    private var manualInputBar: some View {
        HStack(spacing: 8) {
            TextField("Cole ou digite texto para converter em áudio...", text: $manualText, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .lineLimit(1...3)

            Button {
                let trimmed = manualText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                store.addClip(text: trimmed)
                manualText = ""
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.purple)
            }
            .buttonStyle(.plain)
            .disabled(manualText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .help("Adicionar texto")
        }
        .padding(12)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

// MARK: - Clip Card

struct ClipCardView: View {
    let clip: ClipItem
    @EnvironmentObject var store: ClipStore
    @EnvironmentObject var audioPlayer: AudioPlayerService
    @EnvironmentObject var settings: AppSettings
    @State private var isExpanded = false
    @State private var noteText = ""
    @State private var showOriginal = false

    var isCurrentPlaying: Bool {
        audioPlayer.currentClipId == clip.id && audioPlayer.isPlaying
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top row
            HStack(alignment: .top, spacing: 10) {
                // Status indicator
                statusIndicator

                // Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(clip.displayTitle)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(isExpanded ? nil : 2)
                        .foregroundColor(.primary)

                    if let translated = clip.translatedText, translated != clip.originalText {
                        Text(translated)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .lineLimit(isExpanded ? nil : 1)
                    }

                    HStack(spacing: 8) {
                        Text(clip.createdAt.formatted(.dateTime.day().month().hour().minute()))
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)

                        if clip.translatedText != nil && clip.translatedText != clip.originalText {
                            Text("•")
                                .foregroundColor(.secondary)
                            Text("Traduzido")
                                .font(.system(size: 10))
                                .foregroundColor(.orange)
                        }

                        Text("•")
                            .foregroundColor(.secondary)
                        Text(clip.voice.replacingOccurrences(of: "pt-BR-", with: "").replacingOccurrences(of: "Neural", with: ""))
                            .font(.system(size: 10))
                            .foregroundColor(.purple)
                    }
                }

                Spacer()

                // Play button
                if clip.status == .ready {
                    Button {
                        togglePlay()
                    } label: {
                        Image(systemName: isCurrentPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(isCurrentPlaying ? .orange : .indigo)
                    }
                    .buttonStyle(.plain)
                    .help(isCurrentPlaying ? "Pausar" : "Tocar")
                }

                // Expand
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isExpanded.toggle()
                    }
                } label: {
                    Image(systemName: isExpanded ? "chevron.up.circle" : "chevron.down.circle")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(12)

            // Expanded section
            if isExpanded {
                Divider()
                    .padding(.horizontal, 12)

                VStack(alignment: .leading, spacing: 10) {
                    // Original text
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ORIGINAL")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.secondary)
                        Text(clip.originalText)
                            .font(.system(size: 12))
                            .textSelection(.enabled)
                    }

                    // Translated
                    if let translated = clip.translatedText, translated != clip.originalText {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("TRADUÇÃO PT-BR")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.secondary)
                            Text(translated)
                                .font(.system(size: 12))
                                .textSelection(.enabled)
                        }
                    }

                    // Note / Vocabulary
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("NOTA")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.secondary)
                            if clip.note != nil && !(clip.note?.isEmpty ?? true) {
                                Text("AUTO")
                                    .font(.system(size: 7, weight: .bold))
                                    .foregroundColor(.purple)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(Color.purple.opacity(0.1))
                                    .cornerRadius(3)
                            }
                        }
                        if let note = clip.note, !note.isEmpty {
                            Text(note)
                                .font(.system(size: 11, design: .rounded))
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(8)
                                .background(Color.purple.opacity(0.05))
                                .cornerRadius(6)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(Color.purple.opacity(0.1), lineWidth: 1)
                                )
                        }
                        TextField("Adicionar nota manual...", text: $noteText, axis: .vertical)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11))
                            .padding(6)
                            .background(Color(nsColor: .textBackgroundColor))
                            .cornerRadius(4)
                            .lineLimit(1...3)
                            .onAppear {
                                noteText = ""
                            }
                            .onChange(of: noteText) { _, newValue in
                                if !newValue.isEmpty {
                                    store.updateNote(clip.id, note: (clip.note ?? "") + "\n" + newValue)
                                    noteText = ""
                                }
                            }
                    }

                    // Audio player bar
                    if clip.status == .ready, audioPlayer.currentClipId == clip.id {
                        audioBar
                    }

                    // Actions
                    HStack {
                        if let url = clip.audioURL {
                            Button("Revelar") {
                                NSWorkspace.shared.activateFileViewerSelecting([url])
                            }
                            .font(.system(size: 10))
                        }
                        Spacer()
                        Button(role: .destructive) {
                            store.deleteClip(clip.id)
                        } label: {
                            Label("Excluir", systemImage: "trash")
                                .font(.system(size: 10))
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.red)
                    }
                }
                .padding(12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(nsColor: .controlBackgroundColor))
                .shadow(color: .black.opacity(0.06), radius: 3, x: 0, y: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isCurrentPlaying ? Color.orange.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }

    // MARK: - Status Indicator

    private var statusIndicator: some View {
        Group {
            switch clip.status {
            case .pending:
                Circle().fill(Color.gray.opacity(0.3)).frame(width: 10, height: 10)
            case .translating:
                ProgressView().controlSize(.mini)
            case .synthesizing:
                ProgressView().controlSize(.mini)
            case .ready:
                Circle()
                    .fill(Color.green)
                    .frame(width: 10, height: 10)
                    .shadow(color: .green.opacity(0.4), radius: 3)
            case .error:
                Circle().fill(Color.red).frame(width: 10, height: 10)
            }
        }
        .frame(width: 16, height: 16)
    }

    // MARK: - Audio Bar

    private var audioBar: some View {
        VStack(spacing: 6) {
            // Seek bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.secondary.opacity(0.2))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.indigo)
                        .frame(width: geo.size.width * (audioPlayer.duration > 0 ? audioPlayer.currentTime / audioPlayer.duration : 0))
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let pct = value.location.x / geo.size.width
                            audioPlayer.seek(to: pct * audioPlayer.duration)
                        }
                )
            }
            .frame(height: 6)
            .cornerRadius(3)

            HStack {
                Text(formatTime(audioPlayer.currentTime))
                Spacer()
                // Speed control
                Menu("\(String(format: "%.1f", settings.playbackRate))x") {
                    ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], id: \.self) { rate in
                        Button(String(format: "%.2fx", rate)) {
                            settings.playbackRate = Float(rate)
                            settings.save()
                            audioPlayer.setPlaybackRate(Float(rate))
                        }
                    }
                }
                .menuStyle(.borderlessButton)
                .frame(width: 50)
                .font(.system(size: 10))
                Spacer()
                Text(formatTime(audioPlayer.duration))
            }
            .font(.system(size: 9))
            .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }

    private func togglePlay() {
        if isCurrentPlaying {
            audioPlayer.pause()
        } else if audioPlayer.currentClipId == clip.id {
            audioPlayer.resume()
        } else if let url = clip.audioURL {
            audioPlayer.play(url: url, clipId: clip.id)
            audioPlayer.setPlaybackRate(settings.playbackRate)
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        let m = Int(seconds) / 60
        let s = Int(seconds) % 60
        return String(format: "%d:%02d", m, s)
    }
}
