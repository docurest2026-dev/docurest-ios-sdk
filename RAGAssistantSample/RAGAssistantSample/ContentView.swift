//
//  ContentView.swift
//  RAGAssistantSample
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        ZStack {
            // Main app content
            NavigationStack {
                VStack(spacing: 24) {
                    // Logo
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.blue, Color.purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 100, height: 100)
                            .shadow(color: .blue.opacity(0.4), radius: 16, x: 0, y: 8)
                        
                        Text("🤖")
                            .font(.system(size: 48))
                    }
                    
                    // Title
                    VStack(spacing: 4) {
                        Text("AI Assistant")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Sample App")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    
                    // Instructions Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text("🚀 Quick Start")
                            .font(.headline)
                        
                        Text("""
                        1. Get your API key from dashboard
                        2. Open RAGAssistant.swift
                        3. Replace MOBILE_your_api_key_here
                        4. Tap the chat button below!
                        """)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    }
                    .padding(20)
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 2)
                    .padding(.horizontal)
                    
                    Spacer()
                    
                    // Hint
                    Text("👇 Tap the chat button to start")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.bottom, 100)
                }
                .padding(.top, 60)
                .navigationTitle("Home")
                .navigationBarTitleDisplayMode(.inline)
            }
            
            // Floating chat widget overlay
            FloatingChatButton()
        }
    }
}

#Preview {
    ContentView()
}
