
import SwiftUI

struct PermissionErrorView: View {

    @ObservedObject var permissionManager: PermissionManager

    var body: some View {

        ScrollView {

            VStack(spacing: 24) {

                Image(systemName: "exclamationmark.shield")
                    .font(.system(size: 64))
                    .foregroundStyle(.yellow)
                    .padding(.top, 32)

                Text("撮影の準備が必要です")
                    .font(.title.bold())
                    .multilineTextAlignment(.center)

                Text(
                    "以下の機能へのアクセスを\n"
                    + "許可してください。"
                )
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

                // 許可されていない権限の一覧

                VStack(spacing: 12) {

                    ForEach(
                        permissionManager.missingPermissions
                    ) { permission in

                        permissionRow(permission)
                    }
                }

                // 未確認の権限がある場合

                if permissionManager.missingPermissions.contains(
                    where: {
                        permissionManager.states[$0] == .notDetermined
                    }
                ) {

                    primaryButton("アクセスを許可する") {

                        Task {

                            await permissionManager.requestPermissions()
                        }
                    }
                    .disabled(permissionManager.isRequesting)
                }

                // 拒否・制限されている権限がある場合

                if !permissionManager.deniedPermissions.isEmpty {

                    primaryButton("設定を開く") {

                        permissionManager.openSettings()
                    }

                    Text(
                        "設定から戻ると、\n"
                        + "自動的に権限を確認します。"
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                }

                if permissionManager.isRequesting {

                    ProgressView()
                        .tint(.white)
                }

                Button("権限を再確認する") {

                    permissionManager.refreshPermissions()
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .disabled(permissionManager.isRequesting)
                
                Link(
                    "プライバシーポリシー",
                    destination: URL(
                        string: "https://takumisakaguchi.github.io/hai-cheese-support/privacy.html"
                    )!
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
                .underline()


            }
            .padding(.horizontal, 28)
            .padding(.bottom, 32)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }


    // MARK: - 権限の表示

    private func permissionRow(
        _ permission: AppPermission
    ) -> some View {

        HStack(spacing: 16) {

            Image(systemName: permission.icon)
                .font(.system(size: 24))
                .foregroundStyle(.white)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 6) {

                Text(permission.title)
                    .font(.headline)

                Text(permission.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(permissionStatus(permission))
                    .font(.caption)
                    .foregroundStyle(.yellow)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
    }


    // MARK: - 権限状態の表示

    private func permissionStatus(
        _ permission: AppPermission
    ) -> String {

        switch permissionManager.states[permission] {

        case .authorized:
            return "許可済み"

        case .notDetermined:
            return "許可が必要です"

        case .denied:
            return "許可されていません"

        case .restricted:
            return "端末の設定などにより制限されています"

        case nil:
            return "確認中"
        }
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

    PermissionErrorView(
        permissionManager: PermissionManager()
    )
}

