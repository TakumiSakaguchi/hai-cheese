
import SwiftUI
import UIKit
import AVFoundation

struct ContentView: View {

    @StateObject private var cameraManager = CameraManager()
    @StateObject private var speechManager = SpeechManager()
    @StateObject private var permissionManager = PermissionManager()

    @Environment(\.scenePhase) private var scenePhase

    @State private var pinchStartZoom: CGFloat? = nil
    @State private var showFlash = false
    @State private var showPhotoPreview = false
    
    @AppStorage("hasCompletedTutorial")
    private var hasCompletedTutorial = false

    private let zoomOptions: [CGFloat] = [
        1.0, 1.5, 2.0
    ]
    
    
    var body: some View {

        Group {

            if !hasCompletedTutorial {

                TutorialView(
                    speechManager: speechManager,
                    permissionManager: permissionManager,
                    onFinish: {

                        speechManager.stopListening()

                        speechManager.finishTutorialMode()

                        permissionManager.refreshPermissions()

                        hasCompletedTutorial = true
                    }
                )

            } else if permissionManager.allPermissionsGranted {

                cameraView

            } else {

                PermissionErrorView(
                    permissionManager: permissionManager
                )
            }
        }
        .onAppear {

            permissionManager.refreshPermissions()
        }
        .onChange(of: scenePhase) { _, newPhase in

            if newPhase == .active {

                permissionManager.refreshPermissions()
            }
        }
        .onChange(
            of: permissionManager.allPermissionsGranted
        ) { _, granted in

            if !granted {

                speechManager.stopListening()

                cameraManager.stopCamera()

                showPhotoPreview = false
            }
        }
    }


    private var cameraView: some View {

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

            // MARK: - 撮影フラッシュ

            .overlay {

                Color.white
                    .opacity(showFlash ? 1.0 : 0.0)
                    .allowsHitTesting(false)
            }

            // MARK: - 下部操作エリア

            VStack(spacing: 4) {

                HStack(spacing: 12) {

                    ForEach(zoomOptions, id: \.self) { factor in

                        zoomButton(factor)
                    }
                }

                HStack(spacing: 8) {

                    // サムネイル

                    Button {

                        speechManager.stopListening()
                        showPhotoPreview = true

                    } label: {

                        Group {

                            if let image = cameraManager.lastCapturedImage {

                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()

                            } else {

                                ZStack {

                                    Color.white.opacity(0.1)

                                    Image(systemName: "photo")
                                        .font(.system(size: 18))
                                        .foregroundStyle(.gray)
                                }
                            }
                        }
                        .frame(width: 40, height: 40)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 6)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(
                        cameraManager.lastCapturedImage == nil
                        || cameraManager.isCapturing
                    )

                    // 撮影案内

                    VStack(spacing: 3) {

                        Text("「はいチーズ」で撮影")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white)

                        Text(cameraManager.statusMessage)
                            .font(.system(size: 11))
                            .foregroundStyle(.gray)
                    }
                    .frame(maxWidth: .infinity)
                    
                    // アプリ情報メニュー

                    Menu {

                        Link(destination: URL(
                            string: "https://takumisakaguchi.github.io/hai-cheese-support/privacy.html"
                        )!) {
                            Label(
                                "プライバシーポリシー",
                                systemImage: "hand.raised"
                            )
                        }

                        Link(destination: URL(
                            string: "https://takumisakaguchi.github.io/hai-cheese-support/"
                        )!) {
                            Label(
                                "サポートページ",
                                systemImage: "questionmark.circle"
                            )
                        }

                    } label: {

                        Image(systemName: "info.circle")
                            .font(.system(size: 24))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("アプリ情報")

                }
                .padding(.horizontal, 12)
            }
            .padding(.bottom, 6)

        }

        // MARK: - 画面全体の設定

        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .background(
            Color.black.ignoresSafeArea()
        )
        .preferredColorScheme(.dark)

        // MARK: - 撮影写真の確認

        .fullScreenCover(
            isPresented: $showPhotoPreview,
            onDismiss: {

                startCameraIfReady()
            }
        ) {

            ZStack(alignment: .topTrailing) {

                Color.black
                    .ignoresSafeArea()

                if let image = cameraManager.lastCapturedImage {

                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(
                            maxWidth: .infinity,
                            maxHeight: .infinity
                        )
                }

                Button {

                    showPhotoPreview = false

                } label: {

                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(.white)
                        .padding(16)
                }
            }
            .onAppear {

                speechManager.stopListening()
                cameraManager.stopCamera()
            }
        }

        // MARK: - 撮影フラッシュ制御

        .onChange(of: cameraManager.shutterEvent) { _, _ in

            showFlash = true

            DispatchQueue.main.asyncAfter(
                deadline: .now() + 0.30
            ) {

                showFlash = false
            }
        }

        
        // MARK: - アプリ起動

        .onAppear {

            speechManager.onTrigger = {
                [weak manager = cameraManager] in

                manager?.capturePhoto()
            }

            startCameraIfReady()
        }

        // MARK: - アプリ状態の変化

        .onChange(of: scenePhase) { _, newPhase in

            if newPhase == .active {

                startCameraIfReady()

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


        // MARK: - 権限確認後のカメラ起動

        private func startCameraIfReady() {

            permissionManager.refreshPermissions()

            guard hasCompletedTutorial,
                  permissionManager.allPermissionsGranted,
                  scenePhase == .active,
                  !showPhotoPreview
            else { return }

            cameraManager.startCamera()

            speechManager.startListening()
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

