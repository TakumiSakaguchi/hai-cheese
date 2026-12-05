import UIKit
import Foundation
import Combine
@preconcurrency import AVFoundation
import Photos

final class CameraManager: NSObject, ObservableObject,
                           nonisolated AVCapturePhotoCaptureDelegate,
                           @unchecked Sendable {

    let session = AVCaptureSession()

    private let photoOutput = AVCapturePhotoOutput()

    private let sessionQueue = DispatchQueue(
        label: "camera.session"
    )

    private var isConfigured = false
    private var captureStartTime: TimeInterval = 0
    
    private var cameraDevice: AVCaptureDevice?
    private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?

    private let maximumAppZoom: CGFloat = 3.0

    @Published private(set) var zoomFactor: CGFloat = 1.0

    @Published var isRunning = false
    @Published var isCapturing = false
    @Published var statusMessage = "カメラ起動待ち"
    
    @Published private(set) var shutterEvent = 0
    
    @Published private(set) var lastCapturedImage: UIImage?

    // MARK: - カメラ使用許可

    func startCamera() {
        
        if !UIDevice.current.isGeneratingDeviceOrientationNotifications {
            UIDevice.current.beginGeneratingDeviceOrientationNotifications()
        }

        switch AVCaptureDevice.authorizationStatus(for: .video) {

        case .authorized:
            configureAndStart()

        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted {
                    self.configureAndStart()
                } else {
                    self.updateStatus("カメラの使用が許可されていません")
                }
            }

        default:
            updateStatus("設定からカメラを許可してください")
        }
    }

    // MARK: - カメラ設定と起動

    private func configureAndStart() {

        sessionQueue.async {

            if !self.isConfigured {

                guard let camera = AVCaptureDevice.default(
                    .builtInWideAngleCamera,
                    for: .video,
                    position: .front
                ) else {
                    self.updateStatus("内側カメラが見つかりません")
                    return
                }

                do {
                    let input = try AVCaptureDeviceInput(
                        device: camera
                    )

                    self.session.beginConfiguration()
                    self.session.sessionPreset = .photo

                    guard self.session.canAddInput(input) else {
                        self.session.commitConfiguration()
                        self.updateStatus("カメラ入力の追加に失敗")
                        return
                    }

                    self.session.addInput(input)

                    guard self.session.canAddOutput(self.photoOutput) else {
                        self.session.removeInput(input)
                        self.session.commitConfiguration()
                        self.updateStatus("写真出力の追加に失敗")
                        return
                    }

                    self.session.addOutput(self.photoOutput)

                    // 最大静止画解像度を設定
                    let dimensions = camera.activeFormat
                        .supportedMaxPhotoDimensions

                    if let maxDimensions = dimensions.max(by: {
                        Int64($0.width) * Int64($0.height)
                        <
                        Int64($1.width) * Int64($1.height)
                    }) {
                        self.photoOutput.maxPhotoDimensions =
                            maxDimensions

                        print(
                            "最大静止画解像度: " +
                            "\(maxDimensions.width) × " +
                            "\(maxDimensions.height)"
                        )
                    }

                    self.photoOutput.maxPhotoQualityPrioritization =
                        .quality
                    
                    
                    // MARK: - ズーム性能の確認

                    print("----- ズーム性能 -----")

                    print("現在の倍率: \(camera.videoZoomFactor)")

                    print("最小倍率: \(camera.minAvailableVideoZoomFactor)")

                    print("最大倍率: \(camera.maxAvailableVideoZoomFactor)")

                    print("フォーマット最大倍率: \(camera.activeFormat.videoMaxZoomFactor)")

                    print("アップスケーリング開始倍率: \(camera.activeFormat.videoZoomFactorUpscaleThreshold)")

                    print("画角: \(camera.activeFormat.videoFieldOfView) 度")

                    print("--------------------")


                    self.session.commitConfiguration()

                    self.cameraDevice = camera

                    self.rotationCoordinator =
                        AVCaptureDevice.RotationCoordinator(
                            device: camera,
                            previewLayer: nil
                        )

                    self.isConfigured = true
                    

                } catch {
                    self.updateStatus(error.localizedDescription)
                    return
                }
            }

            if !self.session.isRunning {
                self.session.startRunning()
            }

            let running = self.session.isRunning

            DispatchQueue.main.async {
                self.isRunning = running
                self.statusMessage = running
                    ? "撮影できます"
                    : "カメラ起動失敗"
            }
        }
    }
    
    
    // MARK: - ズーム制御

    func setZoom(_ factor: CGFloat) {

        sessionQueue.async {

            guard let camera = self.cameraDevice else {
                return
            }

            let minZoom = camera.minAvailableVideoZoomFactor

            let maxZoom = min(
                camera.maxAvailableVideoZoomFactor,
                self.maximumAppZoom
            )

            let newZoom = max(
                minZoom,
                min(factor, maxZoom)
            )

            do {

                try camera.lockForConfiguration()

                camera.videoZoomFactor = newZoom

                camera.unlockForConfiguration()

                DispatchQueue.main.async {

                    self.zoomFactor = newZoom
                }

            } catch {

                print(
                    "ズーム設定エラー: \(error.localizedDescription)"
                )
            }
        }
    }


    // MARK: - カメラ停止

    func stopCamera() {

        sessionQueue.async {

            if self.session.isRunning {
                self.session.stopRunning()
            }

            DispatchQueue.main.async {
                self.isRunning = false
            }
        }
    }

    // MARK: - 撮影方向の取得

    private func getPhotoRotationAngle() -> CGFloat {

        let angle = rotationCoordinator?
            .videoRotationAngleForHorizonLevelCapture ?? 90

        return angle
    }

    
    // MARK: - 写真撮影

    func capturePhoto() {

        guard isRunning, !isCapturing else {
            return
        }

        isCapturing = true
        statusMessage = "撮影中..."

        captureStartTime = ProcessInfo.processInfo.systemUptime

        // 撮影時の端末の向きを取得
        let rotationAngle = getPhotoRotationAngle()

        print("撮影回転角度: \(rotationAngle)°")

        sessionQueue.async {

            guard self.session.isRunning else {
                self.finishCapture("カメラが停止しています")
                return
            }

            let settings = AVCapturePhotoSettings()

            settings.maxPhotoDimensions =
                self.photoOutput.maxPhotoDimensions

            settings.photoQualityPrioritization = .quality
            settings.flashMode = .off

            // 端末の向きに合わせて撮影
            if let connection = self.photoOutput.connection(
                with: .video
            ) {

                if connection.isVideoRotationAngleSupported(
                    rotationAngle
                ) {
                    connection.videoRotationAngle = rotationAngle
                }

                // 内側カメラのミラー設定を維持
                if connection.isVideoMirroringSupported {

                    connection.automaticallyAdjustsVideoMirroring =
                        false

                    connection.isVideoMirrored = true
                }
            }

            self.photoOutput.capturePhoto(
                with: settings,
                delegate: self
            )
        }
    }


    // MARK: - 撮影結果の受け取り

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        
        if let error = error {
            finishCapture(error.localizedDescription)
            return
        }
        
        guard let imageData = photo.fileDataRepresentation() else {
            finishCapture("画像データの取得に失敗")
            return
        }
        
        let elapsed =
        ProcessInfo.processInfo.systemUptime
        - captureStartTime
        
        print("撮影データサイズ: \(imageData.count) bytes")
        
        print(
            String(
                format: "写真データ取得まで: %.1f ms",
                elapsed * 1000
            )
        )
        
        savePhoto(imageData)
    }
    // MARK: - 写真アプリに保存

    private func savePhoto(_ imageData: Data) {

        updateStatus("写真を保存中...")

        PHPhotoLibrary.requestAuthorization(
            for: .addOnly
        ) { status in

            guard status == .authorized || status == .limited else {
                self.finishCapture("写真の保存が許可されていません")
                return
            }

            PHPhotoLibrary.shared().performChanges({

                let request = PHAssetCreationRequest.forAsset()

                request.addResource(
                    with: .photo,
                    data: imageData,
                    options: nil
                )

            }) { success, error in

                if success {

                    let elapsed =
                        ProcessInfo.processInfo.systemUptime
                        - self.captureStartTime

                    print(
                        String(
                            format: "写真保存完了まで: %.1f ms",
                            elapsed * 1000
                        )
                    )

                    self.updateLastCapturedImage(imageData)
                    self.finishCapture("写真を保存しました！")
                    
                } else {
                    self.finishCapture(
                        error?.localizedDescription
                        ?? "保存に失敗しました"
                    )
                }
            }
        }
    }

    // MARK: - 状態表示

    private func updateStatus(_ message: String) {

        DispatchQueue.main.async {
            self.statusMessage = message
        }
    }

    private func finishCapture(_ message: String) {

        DispatchQueue.main.async {
            self.isCapturing = false
            self.statusMessage = message
        }
    }
    
    // MARK: - シャッターイベント

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings
    ) {

        DispatchQueue.main.async {

            self.shutterEvent += 1
        }
    }
    
    // MARK: - 撮影画像の更新

    private func updateLastCapturedImage(_ data: Data) {

        guard let image = UIImage(data: data) else {
            return
        }

        DispatchQueue.main.async {

            self.lastCapturedImage = image
        }
    }
}



