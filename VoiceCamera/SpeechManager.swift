
import Foundation
import Combine
@preconcurrency import AVFoundation
@preconcurrency import Speech


// MARK: - 音声処理専用クラス

private final class AudioController: @unchecked Sendable {

    private let audioEngine = AVAudioEngine()

    private let audioQueue = DispatchQueue(
        label: "speech.audio",
        qos: .userInitiated
    )

    private var tapInstalled = false


    // MARK: - 音声入力開始

    func start(
        request: SFSpeechAudioBufferRecognitionRequest,
        completion: @escaping @Sendable (String?) -> Void
    ) {

        audioQueue.async {

            self.cleanUp()

            do {

                let audioSession =
                    AVAudioSession.sharedInstance()

                try audioSession.setCategory(
                    .record,
                    mode: .measurement,
                    options: []
                )

                try audioSession.setActive(true)

                let inputNode = self.audioEngine.inputNode

                let format = inputNode.outputFormat(
                    forBus: 0
                )

                guard format.sampleRate > 0,
                      format.channelCount > 0 else {

                    self.cleanUp()

                    try? audioSession.setActive(false)

                    completion("マイク入力を取得できません")

                    return
                }

                inputNode.installTap(
                    onBus: 0,
                    bufferSize: 1024,
                    format: format
                ) { buffer, _ in

                    request.append(buffer)
                }

                self.tapInstalled = true

                self.audioEngine.prepare()

                try self.audioEngine.start()

                completion(nil)

            } catch {

                self.cleanUp()

                try? AVAudioSession.sharedInstance()
                    .setActive(false)

                completion(error.localizedDescription)
            }
        }
    }


    // MARK: - 音声入力停止

    func stop(deactivate: Bool = false) {

        audioQueue.async {

            self.cleanUp()

            if deactivate {

                try? AVAudioSession.sharedInstance()
                    .setActive(
                        false,
                        options: .notifyOthersOnDeactivation
                    )
            }
        }
    }


    // MARK: - 音声入力の後処理

    private func cleanUp() {

        audioEngine.stop()

        if tapInstalled {

            audioEngine.inputNode.removeTap(onBus: 0)

            tapInstalled = false
        }
    }
}


// MARK: - 音声認識管理

@MainActor
final class SpeechManager: ObservableObject {

    private let recognizer = SFSpeechRecognizer(
        locale: Locale(identifier: "ja-JP")
    )

    private let audioController = AudioController()

    private var recognitionRequest:
        SFSpeechAudioBufferRecognitionRequest?

    private var recognitionTask:
        SFSpeechRecognitionTask?

    private var shouldListen = false

    private var generation = 0

    private var lastTriggerTime = Date.distantPast

    private let cooldown: TimeInterval = 3.0

    @Published var recognizedText = ""

    @Published var isListening = false

    @Published var statusMessage = "音声認識待ち"

    @Published var recognitionMode = ""

    var onTrigger: (() -> Void)?
    
    // チュートリアル用
    var isTutorialMode = false

    @Published private(set) var tutorialSucceeded = false

    func startTutorialMode() {

        isTutorialMode = true

        tutorialSucceeded = false
    }

    func finishTutorialMode() {

        isTutorialMode = false

        lastTriggerTime = Date.distantPast

        recognizedText = ""
    }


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

                    self.statusMessage =
                        "音声認識が許可されていません"

                    return
                }

                AVAudioApplication.requestRecordPermission {
                    granted in

                    Task { @MainActor in

                        guard self.shouldListen,
                              self.generation == currentGeneration
                        else { return }

                        if granted {

                            self.beginRecognition()

                        } else {

                            self.shouldListen = false

                            self.statusMessage =
                                "マイクが許可されていません"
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

            stopListening()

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

        let currentGeneration = generation

        statusMessage = "音声認識を準備中..."

        // マイク起動前に認識タスクを作成

        startRecognitionTask(
            request: request,
            generation: currentGeneration
        )

        // 音声処理は専用キューで実行

        audioController.start(request: request) {
            [weak self] errorMessage in

            Task { @MainActor [weak self] in

                guard let self,
                      self.shouldListen,
                      self.generation == currentGeneration
                else { return }

                if let errorMessage {

                    self.stopListening()

                    self.statusMessage = errorMessage

                    return
                }

                self.isListening = true

                self.statusMessage =
                    "ハイチーズと言ってください"

                print("音声認識開始")

                print("認識方式: \(self.recognitionMode)")
            }
        }
    }


    // MARK: - 認識タスク

    private func startRecognitionTask(
        request: SFSpeechAudioBufferRecognitionRequest,
        generation currentGeneration: Int
    ) {

        guard let recognizer else {

            stopListening()

            statusMessage = "音声認識を利用できません"

            return
        }

        recognitionTask = recognizer.recognitionTask(
            with: request
        ) { result, error in

            let text =
                result?.bestTranscription.formattedString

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

                    print("音声認識エラー: \(errorMessage)")

                } else if isFinal {

                    self.restartRecognition(after: 0.3)
                }
            }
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

        // チュートリアルモード

        if isTutorialMode {

            if !tutorialSucceeded {

                tutorialSucceeded = true

                statusMessage = "音声認識に成功しました！"

                print("チュートリアル音声認識成功")
            }

            return false
        }

        // 通常の撮影モード

        let elapsed = Date().timeIntervalSince(
            lastTriggerTime
        )

        guard elapsed >= cooldown else {

            return false
        }

        lastTriggerTime = Date()

        print("撮影キーワード検出")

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

        cleanUpRecognition(deactivate: true)

        statusMessage = "音声認識停止中"
    }


    // MARK: - 音声認識の後処理

    private func cleanUpRecognition(
        deactivate: Bool = false
    ) {

        generation += 1

        audioController.stop(deactivate: deactivate)

        recognitionRequest?.endAudio()

        recognitionTask?.cancel()

        recognitionRequest = nil

        recognitionTask = nil

        isListening = false
    }
}

