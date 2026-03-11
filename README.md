# Docurest AI Assistant - iOS SDK

Add an AI-powered floating chat assistant to your iOS app. Built with SwiftUI.

Powered by [Docurest](https://docurest.com).

## Features

- **Floating chat bubble** with animated popup window
- **SwiftUI** native implementation
- **async/await** for modern concurrency
- **UIKit compatible** -- embed via `UIHostingController`
- **Voice support** with speech recognition and text-to-speech
- **Conversation history** maintained across messages

## Quick Start

1. Register your app at [docurest.com/app/admin/mobile-apps](https://docurest.com/app/admin/mobile-apps) and copy your API key
2. Copy the Swift source files into your Xcode project
3. Update `RAGAssistant.swift` with your API key
4. Add `FloatingChatButton()` as an overlay in your main view

```swift
struct ContentView: View {
    var body: some View {
        ZStack {
            // Your app content
            NavigationStack {
                Text("My App")
            }
            
            // Add the floating chat button
            FloatingChatButton()
        }
    }
}
```

## Project Structure

```
RAGAssistantSample/
├── RAGAssistant.swift          # API client
├── ChatWidgetView.swift        # Chat popup UI
├── FloatingChatButton.swift    # Floating action button
├── VoiceManager.swift          # Voice input/output
├── ContentView.swift           # Sample integration
├── RAGAssistantSampleApp.swift # App entry point
└── Assets.xcassets/            # App assets
```

## Requirements

- Xcode 14.0+
- iOS 15.0+ deployment target
- Swift 5.7+
- A [Docurest](https://docurest.com) account

## Documentation

Full integration guide: [docurest.com/app/sdks](https://docurest.com/app/sdks)

## License

MIT License. See [LICENSE](LICENSE) for details.
