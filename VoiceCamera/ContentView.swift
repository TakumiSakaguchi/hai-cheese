
import SwiftUI
import UIKit
import AVFoundation

struct ContentView: View {

    @StateObject private var cameraManager = CameraManager()

    @StateObject private var speechManager = SpeechManager()

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {

        VStack(spacing: 12) {

            Text("はいチーズ")
                .font(.largeTitle)
                .fontWeight(.bold)

            // カメラプレビュー

            CameraPreview(session: cameraManager.session)
                .aspectRatio(3.0 / 4.0, contentMode: .fit)
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

            // カメラ状態

            HStack(spacing: 8) {

                Circle()
                    .fill(
                        cameraManager.isRunning
                        ? Color.green
                        : Color.gray
                    )
                    .frame(width: 10, height: 10)

                Text(
                    cameraManager.isRunning
                    ? "内側カメラ起動中"
                    : "カメラ停止中"
                )
            }
            .font(.caption)

            // 音声認識状態

            HStack(spacing: 8) {

                Image(
                    systemName: speechManager.isListening
                    ? "mic.fill"
                    : "mic.slash.fill"
                )
                .foregroundStyle(
                    speechManager.isListening
                    ? Color.green
                    : Color.gray
                )

                Text(speechManager.statusMessage)
                    .font(.caption)
            }

            // 認識結果

            VStack(spacing: 4) {

                Text("音声認識結果")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(
                    speechManager.recognizedText.isEmpty
                    ? "音声入力待ち..."
                    : speechManager.recognizedText
                )
                .font(.headline)
                .lineLimit(2)

                Text(speechManager.recognitionMode)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(8)
            .background(Color.gray.opacity(0.12))
            .clipShape(
                RoundedRectangle(cornerRadius: 12)
            )

            // 手動シャッター

            Button {

                cameraManager.capturePhoto()

            } label: {

                ZStack {

                    Circle()
                        .strokeBorder(
                            Color.primary,
                            lineWidth: 3
                        )
                        .frame(width: 66, height: 66)

                    Circle()
                        .fill(Color.primary)
                        .frame(width: 52, height: 52)
                }
            }
            .disabled(
                !cameraManager.isRunning
                || cameraManager.isCapturing
            )
            .opacity(
                cameraManager.isCapturing
                || !cameraManager.isRunning
                ? 0.4 : 1.0
            )
            .accessibilityLabel("写真を撮影")

            // 撮影結果

            Text(cameraManager.statusMessage)
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
        .padding()
        .onAppear {

            speechManager.onTrigger = {
                [weak cameraManager] in

                cameraManager?.capturePhoto()
            }

            cameraManager.startCamera()

            if scenePhase == .active {
                speechManager.startListening()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in

            if newPhase == .active {

                cameraManager.startCamera()
                speechManager.startListening()

            } else if newPhase == .background {

                speechManager.stopListening()
                cameraManager.stopCamera()
            }
        }
        .onDisappear {

            speechManager.stopListening()
            cameraManager.stopCamera()
        }
    }
}

// MARK: - カメラプレビュー

struct CameraPreview: UIViewRepresentable {

    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {

        let view = PreviewView()

        view.videoPreviewLayer.session = session

        view.videoPreviewLayer.videoGravity =
            .resizeAspectFill

        return view
    }

    func updateUIView(
        _ uiView: PreviewView,
        context: Context
    ) {
    }
}

class PreviewView: UIView {

    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }
}

