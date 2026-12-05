
import Foundation
import Combine
import UIKit
import AVFoundation
import Speech
import Photos


// MARK: - 権限の種類

enum AppPermission: String, CaseIterable, Identifiable {

    case camera
    case microphone
    case speechRecognition
    case photoLibrary

    var id: String {
        rawValue
    }

    var title: String {

        switch self {

        case .camera:
            return "カメラ"

        case .microphone:
            return "マイク"

        case .speechRecognition:
            return "音声認識"

        case .photoLibrary:
            return "写真の保存"
        }
    }

    var icon: String {

        switch self {

        case .camera:
            return "camera.fill"

        case .microphone:
            return "mic.fill"

        case .speechRecognition:
            return "waveform"

        case .photoLibrary:
            return "photo.on.rectangle"
        }
    }

    var description: String {

        switch self {

        case .camera:
            return "写真を撮影するために必要です。"

        case .microphone:
            return "撮影の合図を聞くために必要です。"

        case .speechRecognition:
            return "「はいチーズ」を認識するために必要です。"

        case .photoLibrary:
            return "撮影した写真を保存するために必要です。"
        }
    }
}


// MARK: - 権限の状態

enum PermissionState {

    case notDetermined
    case authorized
    case denied
    case restricted
}


// MARK: - 権限管理

@MainActor
final class PermissionManager: ObservableObject {

    @Published private(set) var states:
        [AppPermission: PermissionState] = [:]

    @Published private(set) var isRequesting = false


    // MARK: - 初期化

    init() {

        refreshPermissions()
    }


    // MARK: - 全権限の確認

    var allPermissionsGranted: Bool {

        AppPermission.allCases.allSatisfy {

            states[$0] == .authorized
        }
    }


    // MARK: - 許可されていない権限

    var missingPermissions: [AppPermission] {

        AppPermission.allCases.filter {

            states[$0] != .authorized
        }
    }


    // MARK: - 拒否されている権限

    var deniedPermissions: [AppPermission] {

        AppPermission.allCases.filter {

            states[$0] == .denied ||
            states[$0] == .restricted
        }
    }


    // MARK: - 現在の権限を取得

    func refreshPermissions() {

        states = [

            .camera: cameraState(),

            .microphone: microphoneState(),

            .speechRecognition: speechState(),

            .photoLibrary: photoLibraryState()
        ]
    }


    // MARK: - カメラ

    private func cameraState() -> PermissionState {

        switch AVCaptureDevice.authorizationStatus(
            for: .video
        ) {

        case .authorized:
            return .authorized

        case .notDetermined:
            return .notDetermined

        case .denied:
            return .denied

        case .restricted:
            return .restricted

        @unknown default:
            return .restricted
        }
    }


    // MARK: - マイク

    private func microphoneState() -> PermissionState {

        switch AVAudioApplication.shared.recordPermission {

        case .granted:
            return .authorized

        case .undetermined:
            return .notDetermined

        case .denied:
            return .denied

        @unknown default:
            return .restricted
        }
    }


    // MARK: - 音声認識

    private func speechState() -> PermissionState {

        switch SFSpeechRecognizer.authorizationStatus() {

        case .authorized:
            return .authorized

        case .notDetermined:
            return .notDetermined

        case .denied:
            return .denied

        case .restricted:
            return .restricted

        @unknown default:
            return .restricted
        }
    }


    // MARK: - 写真保存

    private func photoLibraryState() -> PermissionState {

        switch PHPhotoLibrary.authorizationStatus(
            for: .addOnly
        ) {

        case .authorized, .limited:
            return .authorized

        case .notDetermined:
            return .notDetermined

        case .denied:
            return .denied

        case .restricted:
            return .restricted

        @unknown default:
            return .restricted
        }
    }


    // MARK: - 未確認の権限を順番に要求

    func requestPermissions() async {

        guard !isRequesting else { return }

        isRequesting = true

        defer {

            refreshPermissions()

            isRequesting = false
        }

        refreshPermissions()

        for permission in AppPermission.allCases {

            guard states[permission] == .notDetermined
            else { continue }

            await requestPermission(permission)

            refreshPermissions()
        }
    }


    // MARK: - 個別の権限要求

    private func requestPermission(
        _ permission: AppPermission
    ) async {

        switch permission {

        case .camera:

            _ = await AVCaptureDevice.requestAccess(
                for: .video
            )

        case .microphone:

            _ = await AVAudioApplication
                .requestRecordPermission()

        case .speechRecognition:

            await withCheckedContinuation {
                (continuation: CheckedContinuation<Void, Never>) in

                SFSpeechRecognizer.requestAuthorization { _ in

                    continuation.resume()
                }
            }

        case .photoLibrary:

            _ = await PHPhotoLibrary.requestAuthorization(
                for: .addOnly
            )
        }
    }


    // MARK: - iPhoneの設定画面を開く

    func openSettings() {

        guard let url = URL(
            string: UIApplication.openSettingsURLString
        ) else { return }

        UIApplication.shared.open(url)
    }
}

