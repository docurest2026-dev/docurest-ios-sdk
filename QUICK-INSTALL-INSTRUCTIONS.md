# Quick Install Instructions - iOS (Swift)

Get the AI Assistant running in 5 minutes!

---

## Prerequisites

- macOS with Xcode 14+ installed
- iOS 15+ Simulator or physical device
- Apple Developer account (for physical device testing)

---

## Step 1: Open the Project

1. Open Xcode
2. Select "Open a project or file"
3. Navigate to `RAGAssistantSample/RAGAssistantSample.xcodeproj`
4. Click "Open"

---

## Step 2: Configure API Key

Edit `RAGAssistantSample/RAGAssistant.swift` and update the configuration:

```swift
private let apiKey = "MOBILE_your_api_key_here"  // From DocuRest Dashboard
private let baseURL = "https://docurest.com"     // Or your custom domain
```

**To get your API key:**
1. Go to https://docurest.com/app/admin/mobile-apps
2. Click "Register App"
3. Select platform: `ios`
4. Enter your Bundle ID (e.g., `com.yourcompany.RAGAssistantSample`)
5. Copy the generated API key

> **Important:** The Bundle ID must match exactly what you registered in the dashboard.

---

## Step 3: Update Bundle ID (Optional)

If you want to use your own Bundle ID:

1. Select the project in the Navigator
2. Select the target "RAGAssistantSample"
3. Go to "Signing & Capabilities"
4. Update the "Bundle Identifier"
5. Update the dashboard registration to match

---

## Step 4: Run the App

### Option A: Run on Simulator

1. Select a simulator from the device dropdown (e.g., "iPhone 15 Pro")
2. Click the "Run" button (or press Cmd+R)

### Option B: Run on Physical Device

1. Connect your iPhone via USB
2. Select your device from the dropdown
3. Sign in with your Apple Developer account if prompted
4. Trust the developer certificate on your device:
   Settings > General > VPN & Device Management
5. Click "Run"

---

## Troubleshooting

### 401 Unauthorized Error
- Check that your API key matches exactly
- Verify the platform is set to `ios` in the dashboard
- Ensure Bundle ID matches the registered app identifier

### Network Error
- Check that App Transport Security allows your domain
- If using custom domain, ensure HTTPS is configured
- Check Info.plist for proper network configuration

### Signing Error
- Ensure you're signed in to Xcode with your Apple ID
- Select a valid development team in project settings
- For physical devices, trust the certificate on device

### Build Error
1. Product > Clean Build Folder (Shift+Cmd+K)
2. Try building again (Cmd+B)

---

## Next Steps

- Read the full SDK guide: `docs/sdk/IOS-SDK-GUIDE.md`
- Customize the chat UI in `ContentView.swift`
- Add voice recognition features (already included!)
- Implement secure API key storage with Keychain

---

Happy coding! 🚀
