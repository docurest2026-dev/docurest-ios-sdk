//
//  RAGAssistant.swift
//  RAGAssistantSample
//
//  API client for AI Assistant with Voice Recognition support
//

import Foundation

class RAGAssistant {
    static let shared = RAGAssistant()
    
    // ============================================
    // ⚠️ CONFIGURATION - REPLACE THESE VALUES ⚠️
    // ============================================
    private let apiKey = "MOBILE_your_api_key_here"
    private let baseURL = "https://docurest.com"
    // ============================================
    
    private init() {}
    
    // MARK: - Models
    
    struct ChatRequest: Codable {
        let message: String
        let conversationId: String?
    }
    
    struct ChatResponse: Codable {
        let conversationId: String
        let answer: String
    }
    
    struct StatusResponse: Codable {
        let valid: Bool
        let reason: String?
        let appName: String?
    }
    
    struct TranscriptionResponse: Codable {
        let success: Bool
        let text: String?
        let durationSeconds: Int?
        let message: String?
    }
    
    struct VoiceUsageResponse: Codable {
        let usedMinutes: Int
        let limitMinutes: Int
        let isEnabled: Bool
    }
    
    enum RAGError: Error, LocalizedError {
        case notConfigured
        case invalidResponse
        case networkError(Error)
        case apiError(String, Int)
        case voiceLimitExceeded
        case voiceNotEnabled
        
        var errorDescription: String? {
            switch self {
            case .notConfigured:
                return "Please configure your API key in RAGAssistant.swift"
            case .invalidResponse:
                return "Invalid response from server"
            case .networkError(let error):
                return "Network error: \(error.localizedDescription)"
            case .apiError(let message, let code):
                return "API error (\(code)): \(message)"
            case .voiceLimitExceeded:
                return "Voice minutes limit exceeded for your plan"
            case .voiceNotEnabled:
                return "Voice recognition not enabled"
            }
        }
    }
    
    // MARK: - Configuration Check
    
    var isConfigured: Bool {
        !apiKey.contains("your_api_key_here")
    }
    
    // MARK: - Chat API
    
    /// Check if the API key is valid
    func checkStatus() async throws -> StatusResponse {
        guard isConfigured else { throw RAGError.notConfigured }
        
        var request = URLRequest(url: URL(string: "\(baseURL)/api/mobile/status")!)
        request.httpMethod = "GET"
        request.addValue(apiKey, forHTTPHeaderField: "X-Mobile-Api-Key")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw RAGError.invalidResponse
        }
        
        if httpResponse.statusCode == 200 {
            return try JSONDecoder().decode(StatusResponse.self, from: data)
        } else {
            throw RAGError.apiError("Status check failed", httpResponse.statusCode)
        }
    }
    
    /// Send a chat message to the AI assistant
    func chat(message: String, conversationId: String? = nil) async throws -> ChatResponse {
        guard isConfigured else { throw RAGError.notConfigured }
        
        var request = URLRequest(url: URL(string: "\(baseURL)/api/mobile/chat")!)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue(apiKey, forHTTPHeaderField: "X-Mobile-Api-Key")
        request.addValue(Bundle.main.bundleIdentifier ?? "", forHTTPHeaderField: "X-App-Package")
        request.addValue("ios", forHTTPHeaderField: "X-App-Platform")
        
        let chatRequest = ChatRequest(message: message, conversationId: conversationId)
        request.httpBody = try JSONEncoder().encode(chatRequest)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw RAGError.invalidResponse
        }
        
        if httpResponse.statusCode == 200 {
            return try JSONDecoder().decode(ChatResponse.self, from: data)
        } else {
            throw RAGError.apiError("Chat request failed", httpResponse.statusCode)
        }
    }
    
    // MARK: - Voice Recognition API
    
    /// Transcribe an audio file to text
    /// - Parameters:
    ///   - audioFileURL: URL to the audio file (m4a, mp3, wav)
    ///   - languageHint: Optional language hint (e.g., "en", "ru", "uz")
    /// - Returns: TranscriptionResponse with the transcribed text
    func transcribeAudio(audioFileURL: URL, languageHint: String? = nil) async throws -> TranscriptionResponse {
        guard isConfigured else { throw RAGError.notConfigured }
        
        // Build URL with optional language hint
        var urlString = "\(baseURL)/api/mobile/voice/transcribe"
        if let hint = languageHint, !hint.isEmpty {
            urlString += "?languageHint=\(hint)"
        }
        
        guard let url = URL(string: urlString) else {
            throw RAGError.invalidResponse
        }
        
        // Read audio file data
        let audioData = try Data(contentsOf: audioFileURL)
        
        // Create multipart form data
        let boundary = UUID().uuidString
        var body = Data()
        
        // Add file field
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(audioFileURL.lastPathComponent)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: audio/mp4\r\n\r\n".data(using: .utf8)!)
        body.append(audioData)
        body.append("\r\n".data(using: .utf8)!)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        // Create request
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.addValue(apiKey, forHTTPHeaderField: "X-Mobile-Api-Key")
        request.addValue(Bundle.main.bundleIdentifier ?? "", forHTTPHeaderField: "X-App-Package")
        request.addValue("ios", forHTTPHeaderField: "X-App-Platform")
        request.httpBody = body
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw RAGError.invalidResponse
        }
        
        switch httpResponse.statusCode {
        case 200:
            return try JSONDecoder().decode(TranscriptionResponse.self, from: data)
        case 429:
            throw RAGError.voiceLimitExceeded
        case 403:
            throw RAGError.voiceNotEnabled
        default:
            throw RAGError.apiError("Transcription failed", httpResponse.statusCode)
        }
    }
    
    /// Get current voice usage and limits
    func getVoiceUsage() async throws -> VoiceUsageResponse {
        guard isConfigured else { throw RAGError.notConfigured }
        
        var request = URLRequest(url: URL(string: "\(baseURL)/api/mobile/voice/usage")!)
        request.httpMethod = "GET"
        request.addValue(apiKey, forHTTPHeaderField: "X-Mobile-Api-Key")
        request.addValue(Bundle.main.bundleIdentifier ?? "", forHTTPHeaderField: "X-App-Package")
        request.addValue("ios", forHTTPHeaderField: "X-App-Platform")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw RAGError.invalidResponse
        }
        
        if httpResponse.statusCode == 200 {
            return try JSONDecoder().decode(VoiceUsageResponse.self, from: data)
        } else {
            throw RAGError.apiError("Failed to get voice usage", httpResponse.statusCode)
        }
    }
}
