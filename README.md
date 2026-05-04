# Rokid Spain Trip Translator iOS


> **🔵 Connectivity Update — May 2025**
> The glasses connection has been migrated from **raw TCP sockets** to
> **Bluetooth via the Rokid AI glasses SDK** (`pod 'RokidSDK' ~> 1.10.2`).
> No Wi-Fi port forwarding is needed. See **SDK Setup** below.

iOS companion app for real-time Spanish/Italian ↔ English translation using Rokid AR glasses.

Converted from the Android original. Uses SFSpeechRecognizer + Apple Translation.framework + Gemini API instead of Android-specific ML Kit and Gemini SDK.

## What it does

- **Continuous speech recognition**: SFSpeechRecognizer listens in the configured foreign language and auto-restarts every 50 seconds.
- **Dual-engine translation**:
  - **Apple Translation.framework** (iOS 17.4+, on-device, offline) — fast local pass
  - **Gemini 2.0 Flash** (cloud, higher quality) — runs in parallel when API key is set
- **Language auto-detection**: NLLanguageRecognizer (native) with heuristic fallback — detects Spanish, Italian, or English and translates to the other language in the selected pair.
- **Glasses display**: TCP server on port 8084 pushes JSON translation events to connected Rokid glasses.
- **History**: All translations shown in reverse-chronological card list on the phone.

## Android → iOS mapping

| Android | iOS |
|---------|-----|
| `SpeechRecognizerManager` | `SpeechService` (SFSpeechRecognizer, auto-restart) |
| `MLKitTranslator` | `AppleTranslator` (Translation.framework, iOS 17.4+) |
| `GeminiTranslator` (Android SDK) | `GeminiTranslator` (REST API via URLSession) |
| `LanguageDetector` | `LanguageDetector` (NLLanguageRecognizer + heuristics) |
| `BluetoothSppManager` | `GlassesServer` (NWListener TCP :8084) |
| `SettingsRepository` | `SettingsStore` (UserDefaults) |

## Setup

1. Open `RokidTranslator.xcodeproj` in Xcode 15+.
2. Set your team in Signing & Capabilities.
3. Build and run on an iPhone (iOS 17+).
4. Tap the gear icon → configure language pair and optional Gemini API key.
5. Tap the mic button to start listening.
6. Point Rokid glasses at `<phone-ip>:8084` to receive translated text.

## Glasses protocol (TCP :8084)

Each message is a JSON object followed by `\n`:

```json
{"type":"partial","text":"hola mun..."}
{"type":"translation","original":"hola mundo","translated":"hello world","sourceLang":"es","targetLang":"en"}
{"type":"status","text":"Translating..."}
```

## Language pairs

- **ES ↔ EN**: Spanish ↔ English
- **IT ↔ EN**: Italian ↔ English

## Requirements

- iOS 17.0+ (17.4+ for on-device Apple Translation)
- Xcode 15+
- Optional: Gemini API key for cloud translation
