
import Foundation
import Combine
@preconcurrency import AVFoundation
@preconcurrency import Speech

@MainActor
final class SpeechManager: ObservableObject {

    private let recognizer = SFSpeechRecognizer(
        locale: Locale(identifier: "ja-JP")
    )

    private let audioEngine = AVAudioEngine()

    private var recognitionRequest:
        SFSpeechAudioBufferRecognitionRequest?

    private var recognitionTask:
        SFSpeechRecognitionTask?

    private var tapInstalled = false
    private var shouldListen = false
    private var generation = 0

    private var lastTriggerTime = Date.distantPast
    private let cooldown: TimeInterval = 3.0

    @Published var recognizedText = ""
    @Published var isListening = false
    @Published var statusMessage = "音声認識待ち"
    @Published var recognitionMode = ""

    var onTrigger: (() -> Void)?

    // MARK: - 使用許可

    func startListening() {

        guard !shouldListen else { return }

        shouldListen = true
        generation += 1

        let currentGeneration = generation

        SFSpeechRecognizer.requestAuthorization { status in

            Task { @MainActor in

                guard self.shouldListen,
                      self.generation == currentGeneration
                else { return }

                guard status == .authorized else {
                    self.shouldListen = false
                    self.statusMessage = "音声認識が許可されていません"
                    return
                }

                AVAudioApplication.requestRecordPermission { granted in

                    Task { @MainActor in

                        guard self.shouldListen,
                              self.generation == currentGeneration
                        else { return }

                        if granted {
                            self.beginRecognition()
                        } else {
                            self.shouldListen = false
                            self.statusMessage = "マイクが許可されていません"
                        }
                    }
                }
            }
        }
    }

    // MARK: - 音声認識開始

    private func beginRecognition() {

        guard shouldListen else { return }

        cleanUpRecognition()

        guard let recognizer,
              recognizer.isAvailable else {

            shouldListen = false
            statusMessage = "音声認識を利用できません"
            return
        }

        let request =
            SFSpeechAudioBufferRecognitionRequest()

        request.shouldReportPartialResults = true

        request.contextualStrings = [
            "ハイチーズ",
            "はいチーズ",
            "はい、チーズ"
        ]

        // オンデバイス認識を優先
        if recognizer.supportsOnDeviceRecognition {

            request.requiresOnDeviceRecognition = true
            recognitionMode = "オンデバイス"

        } else {

            request.requiresOnDeviceRecognition = false
            recognitionMode = "ネットワーク利用の可能性あり"
        }

        recognitionRequest = request

        do {

            let audioSession = AVAudioSession.sharedInstance()

            try audioSession.setCategory(
                .record,
                mode: .measurement,
                options: []
            )

            try audioSession.setActive(true)

            let inputNode = audioEngine.inputNode

            let format = inputNode.outputFormat(forBus: 0)

            guard format.sampleRate > 0,
                  format.channelCount > 0 else {

                stopListening()
                statusMessage = "マイク入力を取得できません"
                return
            }

            inputNode.installTap(
                onBus: 0,
                bufferSize: 1024,
                format: format
            ) { buffer, _ in

                request.append(buffer)
            }

            tapInstalled = true

            audioEngine.prepare()
            try audioEngine.start()

            isListening = true
            statusMessage = "ハイチーズと言ってください"

            let currentGeneration = generation

            recognitionTask = recognizer.recognitionTask(
                with: request
            ) { result, error in

                let text = result?.bestTranscription.formattedString
                let isFinal = result?.isFinal ?? false
                let errorMessage = error?.localizedDescription

                Task { @MainActor in

                    guard self.shouldListen,
                          self.generation == currentGeneration
                    else { return }

                    if let text {

                        self.recognizedText = text

                        if self.checkTrigger(text) {
                            return
                        }
                    }

                    if let errorMessage {

                        self.stopListening()
                        self.statusMessage = errorMessage

                    } else if isFinal {

                        self.restartRecognition(
                            after: 0.3
                        )
                    }
                }
            }

            print("音声認識開始")
            print("認識方式: \(recognitionMode)")

        } catch {

            stopListening()
            statusMessage = error.localizedDescription
        }
    }

    // MARK: - キーワード検出

    private func checkTrigger(_ text: String) -> Bool {

        let normalized = text
            .applyingTransform(
                .hiraganaToKatakana,
                reverse: false
            )?
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")
            .replacingOccurrences(of: "、", with: "")
            .replacingOccurrences(of: "。", with: "")
            .replacingOccurrences(of: "！", with: "")
            .replacingOccurrences(of: "!", with: "")
            ?? text

        guard normalized.contains("ハイチーズ") else {
            return false
        }

        let elapsed = Date().timeIntervalSince(
            lastTriggerTime
        )

        guard elapsed >= cooldown else {
            return false
        }

        lastTriggerTime = Date()

        print("撮影キーワード検出: \(text)")

        onTrigger?()

        restartRecognition(after: cooldown)

        statusMessage = "ハイチーズを検出しました！"

        return true
    }

    // MARK: - 音声認識の再開

    private func restartRecognition(
        after delay: TimeInterval
    ) {

        cleanUpRecognition()

        let currentGeneration = generation

        DispatchQueue.main.asyncAfter(
            deadline: .now() + delay
        ) {

            guard self.shouldListen,
                  self.generation == currentGeneration
            else { return }

            self.recognizedText = ""
            self.beginRecognition()
        }
    }

    // MARK: - 音声認識停止

    func stopListening() {

        shouldListen = false

        cleanUpRecognition()

        try? AVAudioSession.sharedInstance().setActive(
            false,
            options: .notifyOthersOnDeactivation
        )

        statusMessage = "音声認識停止中"
    }

    private func cleanUpRecognition() {

        generation += 1

        audioEngine.stop()

        if tapInstalled {

            audioEngine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }

        recognitionRequest?.endAudio()
        recognitionTask?.cancel()

        recognitionRequest = nil
        recognitionTask = nil

        isListening = false
    }
}

