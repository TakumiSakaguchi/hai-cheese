
import SwiftUI
import UIKit
import AVFoundation

struct ContentView: View {

    @StateObject private var cameraManager = CameraManager()

    var body: some View {

        VStack(spacing: 20) {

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
            .font(.subheadline)

            // シャッターボタン
            Button {
                cameraManager.capturePhoto()
            } label: {

                ZStack {

                    Circle()
                        .strokeBorder(
                            Color.primary,
                            lineWidth: 3
                        )
                        .frame(width: 76, height: 76)

                    Circle()
                        .fill(Color.primary)
                        .frame(width: 62, height: 62)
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

            // ステータスメッセージ
            Text(cameraManager.statusMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Spacer(minLength: 0)
        }
        .padding()
        .onAppear {
            cameraManager.startCamera()
        }
        .onDisappear {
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

