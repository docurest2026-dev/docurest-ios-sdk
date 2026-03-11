//
//  FloatingChatButton.swift
//  RAGAssistantSample
//
//  The floating action button that opens the chat
//

import SwiftUI

struct FloatingChatButton: View {
    @State private var showChat = false
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            // Transparent layer to capture touches
            Color.clear
            
            // Backdrop
            if showChat {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            showChat = false
                        }
                    }
                    .transition(.opacity)
            }
            
            // Chat popup
            if showChat {
                ChatWidgetView(isPresented: $showChat)
                    .padding(.trailing, 16)
                    .padding(.bottom, 90)
                    .transition(.scale(scale: 0.8, anchor: .bottomTrailing).combined(with: .opacity))
            }
            
            // Floating button
            if !showChat {
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        showChat = true
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.blue, Color.blue.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 60, height: 60)
                            .shadow(color: .blue.opacity(0.4), radius: 8, x: 0, y: 4)
                        
                        Image(systemName: "message.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                }
                .padding(.trailing, 20)
                .padding(.bottom, 30)
                .transition(.scale.combined(with: .opacity))
            }
        }
    }
}

#Preview {
    FloatingChatButton()
}
