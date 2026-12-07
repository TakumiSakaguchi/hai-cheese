
import SwiftUI

struct TutorialView: View {

    @ObservedObject var speechManager: SpeechManager
    @ObservedObject var permissionManager: PermissionManager

    @Environment(\.scenePhase) private var scenePhase

    var onFinish: () -> Void

    @State private var page = 0

    var body: some View {

        VStack(spacing: 24) {

            // ページインジケーター

            HStack(spacing: 8) {

                ForEach(0..<3, id: \.self) { index in

                    Circle()
                        .fill(
                            page == index
                            ? Color.white
                            : Color.gray.opacity(0.4)
                        )
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.top, 24)

            Spacer()

            // ページ内容

            switch page {

            case 0:
                introductionPage

            case 1:
                permissionPage

            default:
                voiceTestPage
            }

            Spacer()

            // 下部ボタン

            bottomControls

        }
        .padding(.horizontal, 28)
        .padding(.bottom, 24)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.25), value: page)
        .animation(
            .easeInOut(duration: 0.25),
            value: speechManager.tutorialSucceeded
        )
        .onChange(of: scenePhase) { _, newPhase in

            if newPhase == .active {

                permissionManager.refreshPermissions()

                if page == 1 {

                    startVoiceTestIfReady()

                } else if page == 2 {

                    if !permissionManager.allPermissionsGranted {

                        speechManager.stopListening()

                        page = 1

                    } else if !speechManager.tutorialSucceeded {

                        speechManager.startListening()
                    }
                }

            } else if newPhase == .background {

                speechManager.stopListening()
            }
        }
    }


    // MARK: - 1. アプリの紹介

    private var introductionPage: some View {

        VStack(spacing: 24) {

            Image(systemName: "camera.fill")
                .font(.system(size: 80))
                .foregroundStyle(.white)

            Text("はい、チーズ！")
                .font(.largeTitle.bold())

            Text("声だけで写真が撮れる\nハンズフリーカメラ")
                .font(.title3)
                .multilineTextAlignment(.center)

            Text(
                "シャッターボタンを押す必要はありません。\n"
                + "「はいチーズ」と言うだけで撮影できます。"
            )
            .font(.body)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            HStack(spacing: 12) {

                Image(systemName: "person.crop.rectangle")
                    .font(.title2)

                Text(
                    "このアプリはインカメラ\n"
                    + "（前面カメラ）専用です。"
                )
                .font(.subheadline)
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(
                Color.white.opacity(0.08)
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 16)
            )
        }
    }


    // MARK: - 2. 使用許可の説明

    private var permissionPage: some View {

        VStack(spacing: 24) {

            Image(systemName: "shield.checkered")
                .font(.system(size: 72))

            Text("撮影の準備")
                .font(.largeTitle.bold())

            Text(
                "アプリを使用するために、\n"
                + "以下の機能へのアクセスを許可してください。"
            )
            .font(.body)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            VStack(spacing: 22) {

                permissionRow(
                    icon: "camera.fill",
                    title: "カメラ",
                    description: "写真を撮影するため"
                )

                permissionRow(
                    icon: "mic.fill",
                    title: "マイク",
                    description: "撮影の合図を聞くため"
                )

                permissionRow(
                    icon: "waveform",
                    title: "音声認識",
                    description: "「はいチーズ」を認識するため"
                )

                permissionRow(
                    icon: "photo.on.rectangle",
                    title: "写真の保存",
                    description: "撮影した写真を保存するため"
                )
            }

            Text(
                "対応端末では音声認識を\n"
                + "iPhone内で処理します。"
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
    }


    // MARK: - 3. 音声認識テスト

    private var voiceTestPage: some View {

        VStack(spacing: 24) {

            ZStack {

                Circle()
                    .fill(
                        Color.green.opacity(0.15)
                    )
                    .frame(width: 140, height: 140)

                if speechManager.tutorialSucceeded {

                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(.green)

                } else if speechManager.isListening {

                    Image(systemName: "mic.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.green)

                } else {

                    ProgressView()
                        .tint(.white)
                        .scaleEffect(1.8)
                }
            }

            if speechManager.tutorialSucceeded {

                Text("認識成功！")
                    .font(.largeTitle.bold())

                Text("音声撮影の準備ができました。")
                    .foregroundStyle(.secondary)

            } else {

                Text("はいチーズ！")
                    .font(.largeTitle.bold())

                Text(
                    "実際に声に出して\n"
                    + "「はいチーズ」と言ってみてください。"
                )
                .multilineTextAlignment(.center)

                Text(speechManager.statusMessage)
                    .font(.subheadline)
                    .foregroundStyle(
                        speechManager.isListening
                        ? Color.green
                        : Color.secondary
                    )

                Text("テスト中は写真を撮影しません。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }


    // MARK: - 使用許可の説明行

    private func permissionRow(
        icon: String,
        title: String,
        description: String
    ) -> some View {

        HStack(spacing: 16) {

            Image(systemName: icon)
                .font(.system(size: 24))
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 4) {

                Text(title)
                    .font(.headline)

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }


    // MARK: - 下部ボタン

    private var bottomControls: some View {

        VStack(spacing: 16) {

            if page == 0 {

                primaryButton("次へ") {

                    page = 1
                }

            
            } else if page == 1 {

                Link(
                    "プライバシーポリシー",
                    destination: URL(
                        string: "https://takumisakaguchi.github.io/hai-cheese-support/privacy.html"
                    )!
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
                .underline()

                primaryButton("アクセスを許可する") {


                    Task {

                        await permissionManager.requestPermissions()

                        startVoiceTestIfReady()
                    }
                }
                .disabled(permissionManager.isRequesting)

                if !permissionManager.deniedPermissions.isEmpty {

                    primaryButton("設定を開く") {

                        permissionManager.openSettings()
                    }

                    Text("必要なアクセスを設定から許可してください。")
                        .font(.footnote)
                        .foregroundStyle(.yellow)
                }

                if permissionManager.isRequesting {

                    ProgressView()
                        .tint(.white)
                }

            } else {

                if speechManager.tutorialSucceeded {

                    primaryButton("撮影を始める") {

                        onFinish()
                    }

                } else {

                    primaryButton("もう一度試す") {

                        speechManager.stopListening()

                        speechManager.startTutorialMode()

                        speechManager.startListening()
                    }

                    Button("スキップ") {

                        onFinish()
                    }
                    .font(.subheadline)
                    .foregroundStyle(.gray)
                }
            }
        }
    }
    
    // MARK: - 権限確認後の音声テスト

    private func startVoiceTestIfReady() {

        permissionManager.refreshPermissions()

        guard page == 1,
              !permissionManager.isRequesting,
              permissionManager.allPermissionsGranted,
              scenePhase == .active
        else { return }

        speechManager.startTutorialMode()

        page = 2

        speechManager.startListening()
    }


    // MARK: - 共通ボタン

    private func primaryButton(
        _ title: String,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.headline)
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.white)
                .clipShape(
                    RoundedRectangle(cornerRadius: 14)
                )
        }
        .buttonStyle(.plain)
    }
}


#Preview {

    TutorialView(
        speechManager: SpeechManager(),
        permissionManager: PermissionManager(),
        onFinish: {}
    )
}

#Preview {

    TutorialView(
        speechManager: SpeechManager(),
        permissionManager: PermissionManager(),
        onFinish: {}
    )
}
