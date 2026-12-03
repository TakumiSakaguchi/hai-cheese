
import SwiftUI
import UIKit
import AVFoundation

struct ContentView: View {

    @StateObject private var cameraManager = CameraManager()
    @StateObject private var speechManager = SpeechManager()

    @Environment(\.scenePhase) private var scenePhase

    // ピンチ操作開始時の倍率
    @State private var pinchStartZoom: CGFloat? = nil

    private let zoomOptions: [CGFloat] = [
        1.0, 1.5, 2.0
    ]

    var body: some View {

        VStack(spacing: 6) {

            // MARK: - カメラプレビュー

            CameraPreview(
                session: cameraManager.session
            )
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
            .clipped()
            .gesture(
                MagnifyGesture()

                    .onChanged { value in

                        if pinchStartZoom == nil {
                            pinchStartZoom =
                                cameraManager.zoomFactor
                        }

                        let baseZoom =
                            pinchStartZoom ?? 1.0

                        let sensitivity: CGFloat = 0.5

                        let newZoom =
                            baseZoom * pow(
                                value.magnification,
                                sensitivity
                            )

                        cameraManager.setZoom(newZoom)
                    }

                    .onEnded { _ in
                        pinchStartZoom = nil
                    }
            )

            // MARK: - 音声認識状態

            .overlay(alignment: .top) {

                HStack(spacing: 6) {

                    Image(
                        systemName: speechManager.isListening
                        ? "mic.fill"
                        : "mic.slash.fill"
                    )

                    Text(
                        speechManager.isListening
                        ? "音声認識中"
                        : "音声認識待機中"
                    )
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(
                    speechManager.isListening
                    ? Color.green
                    : Color.gray
                )
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.6))
                .clipShape(Capsule())
                .padding(.top, 8)
                .allowsHitTesting(false)
            }

            // MARK: - 下部操作エリア

            VStack(spacing: 4) {

                HStack(spacing: 12) {

                    ForEach(zoomOptions, id: \.self) { factor in

                        zoomButton(factor)
                    }
                }

                Text("「はいチーズ」で撮影")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white)

                Text(cameraManager.statusMessage)
                    .font(.system(size: 11))
                    .foregroundStyle(.gray)
            }
            .padding(.bottom, 6)

        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .background(
            Color.black.ignoresSafeArea()
        )
        .preferredColorScheme(.dark)

        // MARK: - アプリ起動

        .onAppear {

            speechManager.onTrigger = {
                [weak manager = cameraManager] in

                manager?.capturePhoto()
            }

            cameraManager.startCamera()

            if scenePhase == .active {
                speechManager.startListening()
            }
        }

        // MARK: - アプリ状態の変化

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

    // MARK: - 倍率ボタン

    private func zoomButton(
        _ factor: CGFloat
    ) -> some View {

        let nearestFactor = zoomOptions.min {
            abs($0 - cameraManager.zoomFactor)
            < abs($1 - cameraManager.zoomFactor)
        }

        let isSelected = nearestFactor == factor

        let displayFactor = isSelected
            ? cameraManager.zoomFactor
            : factor

        return Button {

            cameraManager.setZoom(factor)

        } label: {

            Text(
                String(
                    format: "%.1f×",
                    Double(displayFactor)
                )
            )
            .font(.system(size: 13, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(
                isSelected ? Color.yellow : Color.white
            )
            .frame(width: 36, height: 36)
            .background(
                isSelected
                ? Color.white.opacity(0.22)
                : Color.white.opacity(0.10)
            )
            .clipShape(Circle())
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!cameraManager.isRunning)
    }
}

// MARK: - カメラプレビュー

struct CameraPreview: UIViewRepresentable {

    let session: AVCaptureSession

    func makeUIView(
        context: Context
    ) -> PreviewView {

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

