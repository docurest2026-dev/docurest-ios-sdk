//
//  VoiceManager.swift
//  RAGAssistantSample
//
//  Handles audio recording and text-to-speech
//

import Foundation
import AVFoundation

/// Configuration for voice features
struct VoiceConfig {
    static let maxRecordingSeconds = 15
    static let minHoldMilliseconds = 500
    static let urgencyThreshold = 5
    static let ttsRate: Float = 0.5
    static let ttsPitch: Float = 1.0
}

/// States for Talking Mode
enum TalkingState {
    case idle
    case recording
    case processing
    case speaking
}

/// Manages voice recording and TTS
class VoiceManager: NSObject, ObservableObject {
    static let shared = VoiceManager()
    
    // MARK: - Published Properties
    
    @Published var isRecording = false
    @Published var talkingState: TalkingState = .idle
    @Published var countdown = VoiceConfig.maxRecordingSeconds
    @Published var voiceEnabled = false
    @Published var ttsMuted = false
    
    // MARK: - Private Properties
    
    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var holdStartTime: Date?
    private var countdownTimer: Timer?
    
    private let synthesizer = AVSpeechSynthesizer()
    private var ttsCompletionHandler: (() -> Void)?
    
    // MARK: - Initialization
    
    override init() {
        super.init()
        synthesizer.delegate = self
        checkMicrophonePermission()
    }
    
    // MARK: - Permission
    
    func checkMicrophonePermission() {
        switch AVAudioSession.sharedInstance().recordPermission {
        case .granted:
            voiceEnabled = true
        case .denied:
            voiceEnabled = false
        case .undetermined:
            voiceEnabled = false
        @unknown default:
            voiceEnabled = false
        }
    }
    
    func requestMicrophonePermission() async -> Bool {
        return await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                DispatchQueue.main.async {
                    self.voiceEnabled = granted
                    continuation.resume(returning: granted)
                }
            }
        }
    }
    
    // MARK: - Recording
    
    /// Start recording audio
    func startRecording() async -> Bool {
        guard !isRecording else { return false }
        
        if !voiceEnabled {
            let granted = await requestMicrophonePermission()
            if !granted { return false }
        }
        
        do {
            // Configure audio session
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            
            // Create recording URL
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            recordingURL = documentsPath.appendingPathComponent("voice_\(Date().timeIntervalSince1970).m4a")
            
            // Recording settings
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            
            audioRecorder = try AVAudioRecorder(url: recordingURL!, settings: settings)
            audioRecorder?.record()
            
            await MainActor.run {
                isRecording = true
                holdStartTime = Date()
            }
            
            return true
        } catch {
            print("Recording error: \(error)")
            return false
        }
    }
    
    /// Stop recording and return the audio file URL
    func stopRecording() -> URL? {
        guard isRecording, let recorder = audioRecorder else { return nil }
        
        recorder.stop()
        isRecording = false
        
        let url = recordingURL
        audioRecorder = nil
        recordingURL = nil
        
        return url
    }
    
    /// Check if recording was held long enough
    func wasHeldLongEnough() -> Bool {
        guard let startTime = holdStartTime else { return false }
        let duration = Date().timeIntervalSince(startTime) * 1000
        return duration >= Double(VoiceConfig.minHoldMilliseconds)
    }
    
    // MARK: - Talking Mode
    
    /// Start recording for Talking Mode
    func startTalkingRecording() async -> Bool {
        guard talkingState == .idle else { return false }
        
        let success = await startRecording()
        if success {
            await MainActor.run {
                talkingState = .recording
                startCountdown()
            }
        }
        return success
    }
    
    /// Stop recording for Talking Mode
    func stopTalkingRecording(cancelled: Bool = false) -> URL? {
        stopCountdown()
        
        guard talkingState == .recording else { return nil }
        
        let url = stopRecording()
        
        if cancelled || !wasHeldLongEnough() {
            // Delete the file if cancelled or too short
            if let url = url {
                try? FileManager.default.removeItem(at: url)
            }
            talkingState = .idle
            return nil
        }
        
        return url
    }
    
    /// Set talking state
    func setTalkingState(_ state: TalkingState) {
        talkingState = state
    }
    
    // MARK: - Countdown
    
    private func startCountdown() {
        countdown = VoiceConfig.maxRecordingSeconds
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.countdown -= 1
            if self.countdown <= 0 {
                // Time's up - stop recording
                _ = self.stopTalkingRecording()
            }
        }
    }
    
    private func stopCountdown() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        countdown = VoiceConfig.maxRecordingSeconds
    }
    
    // MARK: - TTS
    
    /// Speak text using TTS
    func speak(_ text: String, completion: (() -> Void)? = nil) {
        guard !ttsMuted else {
            completion?()
            return
        }
        
        // Stop any current speech
        synthesizer.stopSpeaking(at: .immediate)
        
        ttsCompletionHandler = completion
        
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = VoiceConfig.ttsRate
        utterance.pitchMultiplier = VoiceConfig.ttsPitch
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        
        synthesizer.speak(utterance)
    }
    
    /// Stop speaking
    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
        ttsCompletionHandler?()
        ttsCompletionHandler = nil
        
        if talkingState == .speaking {
            talkingState = .idle
        }
    }
    
    /// Toggle TTS mute
    func toggleMute() {
        ttsMuted.toggle()
        if ttsMuted {
            stopSpeaking()
        }
    }
    
    // MARK: - Cleanup
    
    func cleanup() {
        stopRecording()
        stopCountdown()
        stopSpeaking()
        talkingState = .idle
    }
}

// MARK: - AVSpeechSynthesizerDelegate

extension VoiceManager: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.ttsCompletionHandler?()
            self.ttsCompletionHandler = nil
            
            if self.talkingState == .speaking {
                self.talkingState = .idle
            }
        }
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.ttsCompletionHandler?()
            self.ttsCompletionHandler = nil
        }
    }
}
