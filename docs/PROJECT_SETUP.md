# Xcode setup (5 min)

These files are the source — they don't include a `.xcodeproj` so they're easy to inspect. Wire-up:

## 1. New project

- Xcode → New Project → iOS App
- Product Name: `ParrotCompanion`
- Interface: SwiftUI
- Language: Swift
- Minimum Deployment: iOS 17.0

## 2. Drop in sources

Drag the following folders into the main app target:
- `ParrotCompanion/Models/`
- `ParrotCompanion/Audio/`
- `ParrotCompanion/Views/`
- Replace the generated `ParrotCompanionApp.swift` with the one in this repo

## 3. Add the Widget extension

- File → New → Target → Widget Extension
- Product Name: `ParrotWidget`
- Include Live Activity: ✅
- Replace generated files with `ParrotWidget/ParrotWidget.swift`
- Add `ParrotLiveActivity/StreakAttributes.swift` to **both** targets (Target Membership)

Also add `Models/Phrase.swift` and `Models/PhraseStore.swift` to the widget target so the timeline provider can read shared state.

## 4. Capabilities

On **both** the main app and the widget extension targets:

**Signing & Capabilities → + Capability → App Groups**
- Add group: `group.com.parrotapp.companion`

On the main app only:

**Signing & Capabilities → + Capability → Background Modes**
- Check: Audio, AirPlay, and Picture in Picture

## 5. Info.plist (main app)

Add the following keys:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>We listen so you can hear how close your pronunciation is.</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>Speech recognition runs on-device to score your pronunciation.</string>
<key>NSSupportsLiveActivities</key>
<true/>
```

## 6. Build and run

- Run on a physical device (Simulator can't access microphone reliably and won't render Lock Screen widgets)
- After first launch, lock the device and add the widget from the home screen long-press menu
- Tap "Start" on the Live Activity row, then lock the phone to see it
- Tap "Start" on the Hands-free Review row, lock the phone, control playback from the lock screen or AirPods

## Known caveats

- The demo seeds 12 hardcoded phrases. Replace `PhraseStore.seedIfEmpty()` with your API client.
- `SFSpeechRecognizer` on-device support varies by locale and device — Spanish (es-MX) is supported on A12+ chips for iOS 17+. The code falls back to server recognition where on-device isn't available.
- App Group ID is illustrative — change `PhraseStore.appGroupID` to whatever ID you provision in your Apple Developer team.
