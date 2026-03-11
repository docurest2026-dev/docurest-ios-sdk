//
//  ChatWidgetView.swift
//  RAGAssistantSample
//
//  The popup chat window UI with Voice Recognition and Talking Mode
//

import SwiftUI

struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

struct ChatWidgetView: View {
    @Binding var isPresented: Bool
    @StateObject private var voiceManager = VoiceManager.shared
    
    @State private var messages: [ChatMessage] = [
        ChatMessage(text: "Hi! How can I help you today?", isUser: false)
    ]
    @State private var inputText = ""
    @State private var isLoading = false
    @State private var loadingText = "Thinking..."
    @State private var conversationId: String?
    @State private var showConfigWarning = false
    @State private var isTalkingMode = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            // Config Warning
            if showConfigWarning {
                configWarningView
            }
            
            // Content (Normal or Talking Mode)
            if isTalkingMode {
                talkingModeContent
            } else {
                normalChatContent
            }
        }
        .frame(width: 340, height: 500)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.2), radius: 16, x: 0, y: 8)
        .onAppear {
            showConfigWarning = !RAGAssistant.shared.isConfigured
        }
        .onDisappear {
            voiceManager.cleanup()
            isTalkingMode = false
        }
    }
    
    // MARK: - Header
    
    private var headerView: some View {
        HStack {
            Text("AI Assistant")
                .font(.headline)
                .foregroundColor(.white)
            Spacer()
            
            // Talking Mode Toggle
            if voiceManager.voiceEnabled {
                Button(action: toggleTalkingMode) {
                    Image(systemName: isTalkingMode ? "headphones" : "mic.fill")
                        .foregroundColor(.white)
                        .padding(8)
                        .background(isTalkingMode ? Color.white.opacity(0.3) : Color.white.opacity(0.1))
                        .clipShape(Circle())
                }
            }
            
            // Close Button
            Button(action: closeChat) {
                Image(systemName: "xmark")
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color.white.opacity(0.2))
                    .clipShape(Circle())
            }
        }
        .padding()
        .background(Color.blue)
    }
    
    // MARK: - Config Warning
    
    private var configWarningView: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text("Configure your API key in RAGAssistant.swift")
                .font(.caption)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(Color.yellow.opacity(0.2))
    }
    
    // MARK: - Normal Chat Content
    
    private var normalChatContent: some View {
        VStack(spacing: 0) {
            // Messages
            messagesListView
            
            // Loading
            if isLoading {
                loadingView
            }
            
            // Input
            inputAreaView
        }
    }
    
    // MARK: - Talking Mode Content
    
    private var talkingModeContent: some View {
        VStack(spacing: 0) {
            // Messages (top half)
            messagesListView
                .frame(maxHeight: .infinity)
            
            // Controls (bottom half)
            talkingControlsView
                .frame(maxHeight: .infinity)
        }
    }
    
    // MARK: - Messages List
    
    private var messagesListView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(messages) { message in
                        MessageBubble(message: message)
                            .id(message.id)
                    }
                }
                .padding()
            }
            .onChange(of: messages.count) {
                if let last = messages.last {
                    withAnimation {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        HStack(spacing: 8) {
            ProgressView()
                .scaleEffect(0.8)
            Text(loadingText)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
    }
    
    // MARK: - Input Area
    
    private var inputAreaView: some View {
        HStack(spacing: 12) {
            // Voice Button
            if voiceManager.voiceEnabled {
                voiceButton
            }
            
            // Text Input
            TextField("Ask a question...", text: $inputText)
                .textFieldStyle(.roundedBorder)
                .disabled(isLoading)
            
            // Send Button
            Button(action: { sendMessage() }) {
                Image(systemName: "paperplane.fill")
                    .foregroundColor(.white)
                    .padding(12)
                    .background(inputText.isEmpty || isLoading ? Color.gray : Color.blue)
                    .clipShape(Circle())
            }
            .disabled(inputText.isEmpty || isLoading)
        }
        .padding()
        .background(Color(.systemGray6))
    }
    
    // MARK: - Voice Button
    
    private var voiceButton: some View {
        Button(action: {}) {
            Image(systemName: voiceManager.isRecording ? "stop.fill" : "mic.fill")
                .foregroundColor(.white)
                .padding(12)
                .background(voiceManager.isRecording ? Color.red : Color.green)
                .clipShape(Circle())
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !voiceManager.isRecording {
                        Task {
                            await startVoiceRecording()
                        }
                    }
                }
                .onEnded { _ in
                    stopVoiceRecording()
                }
        )
    }
    
    // MARK: - Talking Controls
    
    private var talkingControlsView: some View {
        VStack(spacing: 12) {
            // Status Text
            Text(talkingStatusText)
                .font(.headline)
                .foregroundColor(.secondary)
            
            // Countdown (when recording)
            if voiceManager.talkingState == .recording {
                Text("\(voiceManager.countdown)")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(voiceManager.countdown <= VoiceConfig.urgencyThreshold ? .red : .green)
            }
            
            // Talk Button
            talkButton
            
            // Stop Speaking Button (when speaking)
            if voiceManager.talkingState == .speaking {
                Button(action: { voiceManager.stopSpeaking() }) {
                    Label("Stop", systemImage: "stop.fill")
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.red)
                        .cornerRadius(20)
                }
            }
            
            // Mute Toggle
            Button(action: { voiceManager.toggleMute() }) {
                Label(
                    voiceManager.ttsMuted ? "Muted" : "TTS On",
                    systemImage: voiceManager.ttsMuted ? "speaker.slash.fill" : "speaker.wave.2.fill"
                )
                .font(.caption)
                .foregroundColor(.secondary)
            }
            
            // Exit Button
            Button(action: exitTalkingMode) {
                Text("Exit Talking Mode")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
    }
    
    // MARK: - Talk Button
    
    private var talkButton: some View {
        Button(action: {}) {
            Image(systemName: talkButtonIcon)
                .font(.largeTitle)
                .foregroundColor(.white)
                .frame(width: 80, height: 80)
                .background(talkButtonColor)
                .clipShape(Circle())
                .shadow(color: talkButtonColor.opacity(0.4), radius: 8, x: 0, y: 4)
                .scaleEffect(voiceManager.talkingState == .recording ? 1.1 : 1.0)
                .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: voiceManager.talkingState == .recording)
        }
        .disabled(voiceManager.talkingState == .processing || voiceManager.talkingState == .speaking)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if voiceManager.talkingState == .idle {
                        Task {
                            await startTalkingRecording()
                        }
                    }
                }
                .onEnded { _ in
                    stopTalkingRecording()
                }
        )
    }
    
    // MARK: - Computed Properties
    
    private var talkingStatusText: String {
        switch voiceManager.talkingState {
        case .idle:
            return "Hold to Talk"
        case .recording:
            return "Recording..."
        case .processing:
            return "Processing..."
        case .speaking:
            return "Speaking..."
        }
    }
    
    private var talkButtonColor: Color {
        switch voiceManager.talkingState {
        case .idle:
            return .blue
        case .recording:
            return voiceManager.countdown <= VoiceConfig.urgencyThreshold ? .red : .green
        case .processing:
            return .orange
        case .speaking:
            return .purple
        }
    }
    
    private var talkButtonIcon: String {
        switch voiceManager.talkingState {
        case .idle:
            return "mic.fill"
        case .recording:
            return "stop.fill"
        case .processing:
            return "hourglass"
        case .speaking:
            return "speaker.wave.2.fill"
        }
    }
    
    // MARK: - Actions
    
    private func closeChat() {
        voiceManager.cleanup()
        isTalkingMode = false
        withAnimation(.spring(response: 0.3)) {
            isPresented = false
        }
    }
    
    private func toggleTalkingMode() {
        withAnimation {
            isTalkingMode.toggle()
            if !isTalkingMode {
                voiceManager.cleanup()
            }
        }
    }
    
    private func exitTalkingMode() {
        voiceManager.cleanup()
        withAnimation {
            isTalkingMode = false
        }
    }
    
    private func sendMessage(_ text: String? = nil, speakResponse: Bool = false) {
        let message = (text ?? inputText).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return }
        
        messages.append(ChatMessage(text: message, isUser: true))
        inputText = ""
        
        // Check if configured
        guard RAGAssistant.shared.isConfigured else {
            messages.append(ChatMessage(text: "⚠️ Please configure your API key in RAGAssistant.swift", isUser: false))
            return
        }
        
        isLoading = true
        loadingText = "Thinking..."
        
        Task {
            do {
                let response = try await RAGAssistant.shared.chat(
                    message: message,
                    conversationId: conversationId
                )
                await MainActor.run {
                    conversationId = response.conversationId
                    messages.append(ChatMessage(text: response.answer, isUser: false))
                    isLoading = false
                    
                    // Speak response in talking mode
                    if speakResponse && isTalkingMode {
                        voiceManager.setTalkingState(.speaking)
                        voiceManager.speak(response.answer)
                    }
                }
            } catch {
                await MainActor.run {
                    let errorMsg = "Error: \(error.localizedDescription)"
                    messages.append(ChatMessage(text: errorMsg, isUser: false))
                    isLoading = false
                    
                    if speakResponse && isTalkingMode {
                        voiceManager.speak(errorMsg)
                    }
                }
            }
        }
    }
    
    // MARK: - Voice Recording
    
    private func startVoiceRecording() async {
        let success = await voiceManager.startRecording()
        if success {
            await MainActor.run {
                loadingText = "Recording..."
            }
        }
    }
    
    private func stopVoiceRecording() {
        guard let audioURL = voiceManager.stopRecording() else { return }
        transcribeAudio(audioURL)
    }
    
    private func transcribeAudio(_ audioURL: URL, speakAndSend: Bool = false) {
        isLoading = true
        loadingText = "Transcribing..."
        
        Task {
            do {
                let result = try await RAGAssistant.shared.transcribeAudio(audioFileURL: audioURL)
                
                await MainActor.run {
                    if result.success, let text = result.text, !text.isEmpty {
                        if speakAndSend && isTalkingMode {
                            // Talking mode: speak "thinking" then send
                            voiceManager.setTalkingState(.processing)
                            voiceManager.speak("Let me think about this...") {
                                sendMessage(text, speakResponse: true)
                            }
                        } else {
                            // Normal mode: put text in input
                            inputText = text
                            isLoading = false
                        }
                    } else {
                        isLoading = false
                        if isTalkingMode {
                            voiceManager.setTalkingState(.idle)
                        }
                    }
                }
                
                // Clean up file
                try? FileManager.default.removeItem(at: audioURL)
            } catch {
                await MainActor.run {
                    isLoading = false
                    if isTalkingMode {
                        voiceManager.setTalkingState(.idle)
                    }
                }
            }
        }
    }
    
    // MARK: - Talking Mode Recording
    
    private func startTalkingRecording() async {
        _ = await voiceManager.startTalkingRecording()
    }
    
    private func stopTalkingRecording() {
        guard let audioURL = voiceManager.stopTalkingRecording() else { return }
        transcribeAudio(audioURL, speakAndSend: true)
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: ChatMessage
    
    var body: some View {
        HStack {
            if message.isUser { Spacer(minLength: 50) }
            
            Text(message.text)
                .padding(12)
                .background(message.isUser ? Color.blue : Color(.systemGray5))
                .foregroundColor(message.isUser ? .white : .primary)
                .cornerRadius(16)
            
            if !message.isUser { Spacer(minLength: 50) }
        }
    }
}

#Preview {
    ChatWidgetView(isPresented: .constant(true))
}
