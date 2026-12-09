# Hai Cheese | はいチーズ

[日本語](README.md)

A hands-free, voice-activated camera application for iOS.

Simply say "Hai Cheese" (はいチーズ) to take a photo without touching the shutter button.

![App Screenshots](VoiceCamera/hai-cheese-beta.png)

## 1. Motivation

Taking photos with a smartphone sometimes requires awkward physical interaction, particularly when holding the device or taking selfies.

This application combines speech recognition and camera control to reduce physical interaction and provide a more natural photography experience.

The project also serves as a practical exploration of native iOS development, on-device speech recognition, asynchronous programming, user interface design, and application distribution.

## 2. Features

- Voice-activated photo capture using the Japanese phrase "はいチーズ"
- On-device speech recognition on supported devices
- Front-facing camera interface
- Maximum supported still-image resolution
- Zoom buttons and pinch-to-zoom gestures
- Visual shutter feedback
- Thumbnail and full-screen photo previews
- Automatic saving to the photo library
- Device orientation-aware photo capture
- First-launch tutorial and speech recognition test
- Centralized permission management and recovery interface
- Camera and speech recognition lifecycle management

## 3. Tech Stack

| Technology | Purpose |
|---|---|
| Swift | Application development |
| SwiftUI | Declarative user interface |
| UIKit | Camera preview integration |
| AVFoundation | Camera and microphone control |
| Speech Framework | Real-time speech recognition |
| Photos Framework | Photo library integration |
| Combine | State management and UI updates |
| Grand Central Dispatch | Asynchronous processing and dedicated queues |
| Swift Concurrency | MainActor and async/await |
| Xcode | Development, building, and debugging |
| Git / GitHub | Version control |
| TestFlight | Beta testing |

## 4. Architecture

```mermaid
flowchart TD
    A[MyApp] --> B[ContentView]
    B --> C[CameraManager]
    B --> D[SpeechManager]
    B --> E[PermissionManager]
    B --> F[TutorialView]
    B --> G[PermissionErrorView]
    D --> H[AudioController]
    H --> I[AVAudioEngine]
    D --> J[Speech Framework]
    D -->|Voice Trigger| C
    C --> K[AVFoundation]
    C --> L[Photos Framework]
```

### Source File Structure

| File | Responsibility |
|---|---|
| MyApp.swift | Application entry point |
| ContentView.swift | Camera interface and component coordination |
| CameraManager.swift | Camera control, capture, zoom, and photo saving |
| SpeechManager.swift | Audio input, speech recognition, and keyword detection |
| PermissionManager.swift | Centralized permission management |
| TutorialView.swift | First-launch onboarding and speech recognition test |
| PermissionErrorView.swift | Permission error handling and recovery |

## 5. Technical Highlights

### 5.1 Real-Time Speech Recognition and Keyword Detection

The application uses Apple's Speech Framework to recognize speech captured through the microphone in real time.

Recognized text is normalized by converting Hiragana to Katakana and removing spaces and punctuation to accommodate variations in Japanese transcription.

### 5.2 On-Device Speech Recognition

On supported devices, speech recognition is explicitly configured to run locally.

On unsupported devices, Apple's network-based speech recognition may be used.

### 5.3 Asynchronous Processing

Camera operations and audio input processing are managed using separate dedicated dispatch queues.

Time-consuming operations are separated from the main thread to maintain UI responsiveness.

### 5.4 Speech Recognition Task Management

A generation counter is used when restarting speech recognition tasks to invalidate callbacks from previous recognition sessions.

This helps prevent outdated asynchronous callbacks from interfering with the current recognition state.

### 5.5 Duplicate Capture Prevention

A three-second cooldown is applied after keyword detection to prevent repeated photo captures caused by the same speech recognition result.

### 5.6 Image Quality and Orientation Control

The application retrieves the maximum supported still-image resolution and prioritizes image quality during capture.

AVCaptureDevice.RotationCoordinator is used to adjust photo orientation according to the device's physical orientation.

### 5.7 User Interface Design

The application intentionally removes the conventional shutter button and uses speech as its primary capture interface.

Speech recognition status indicators, visual shutter feedback, and photo previews help users understand the current application state.

## 6. Performance

Representative measurements were collected during development using an iPhone 16 Pro.

| Metric | Representative Result |
|---|---|
| Maximum still-image resolution | 4032 × 3024 px |
| Photo data acquisition time | Approximately 0.98–1.01 seconds |
| Photo saving completion time | Approximately 1.14–1.17 seconds |
| Captured image data size | Approximately 2.16–2.84 MB |
| Capture cooldown | 3.0 seconds |

Capture latency is measured from the start of the photo capture operation and does not include speech recognition latency.

These measurements are representative development results and may vary depending on the device and capture conditions.

## 7. Getting Started

### Requirements

- macOS
- Xcode
- Swift
- A physical iOS device equipped with a camera and microphone

### Setup

Clone the repository:

```bash
git clone https://github.com/TakumiSakaguchi/hai-cheese.git
cd hai-cheese
```

1. Open VoiceCamera.xcodeproj in Xcode.
2. Configure your own Development Team under Signing & Capabilities.
3. Change the Bundle Identifier if necessary.
4. Connect your iPhone.
5. Build and run the application.
6. Follow the onboarding tutorial and grant the required permissions.

A physical device is recommended for testing camera and speech recognition functionality.

## 8. Privacy

- On-device speech recognition is used on supported devices.
- Audio and photo data are not transmitted to a developer-operated server.
- Audio recordings are not stored as files by the application.
- Captured photos are saved to the device's photo library.
- Photo library access uses add-only authorization.
- No third-party advertising or analytics SDKs are used.

For further information:

- [Privacy Policy](https://takumisakaguchi.github.io/hai-cheese-support/privacy.html)
- [Support Page](https://takumisakaguchi.github.io/hai-cheese-support/)

## 9. Roadmap

- Automatic recovery from speech recognition errors
- Further validation of concurrency safety
- Unit tests for keyword detection
- Further optimization of photo capture latency
- Exploration of multilingual support

## 10. License

This project is licensed under the MIT License.

See the [LICENSE](LICENSE) file for details.

## 11. Author

Takumi Sakaguchi

Exploring artificial intelligence, computer vision, edge computing, and Human-Computer Interaction (HCI) through independent software development.

- [GitHub](https://github.com/TakumiSakaguchi)