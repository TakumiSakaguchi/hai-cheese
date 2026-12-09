# はいチーズ | Hai Cheese

[English](README.en.md)

声だけで写真を撮影できる、iOS向けハンズフリーカメラアプリ。

「はいチーズ」と声に出すだけで、シャッターボタンに触れることなく写真を撮影できます。

![App Screenshots](VoiceCamera/hai-cheese-beta.png)

## 1. 開発背景 / Motivation

スマートフォンで写真を撮影する際、端末を持ちながらシャッターボタンを押すことが難しい場面があります。

本アプリは、音声認識とカメラ制御を組み合わせることで、撮影時の身体的な操作を減らし、より自然なユーザーインタラクションを実現することを目的としています。

また、個人開発を通じて、iOSネイティブアプリ開発、オンデバイス音声認識、非同期処理、ユーザーインターフェース設計、アプリ配信までの一連の技術を習得することも目的としています。

## 2. 主な機能 / Features

- 「はいチーズ」という音声による自動撮影
- 対応端末でのオンデバイス音声認識
- 前面カメラ専用の撮影インターフェース
- 端末が対応する最大静止画解像度での撮影
- ズームボタンおよびピンチジェスチャーによる倍率調整
- 撮影時の画面フラッシュ
- 撮影画像のサムネイルおよび全画面プレビュー
- 写真ライブラリへの自動保存
- 端末の向きに応じた撮影画像の回転制御
- 初回起動時のチュートリアルと音声認識テスト
- アクセス権限の管理と復旧画面
- アプリのライフサイクルに応じたカメラ・音声認識の制御

## 3. 使用技術 / Tech Stack

| 技術 | 用途 |
|---|---|
| Swift | アプリケーション開発 |
| SwiftUI | ユーザーインターフェース |
| UIKit | カメラプレビューとの連携 |
| AVFoundation | カメラ・マイク制御 |
| Speech Framework | リアルタイム音声認識 |
| Photos Framework | 写真ライブラリへの保存 |
| Combine | 状態管理・UI更新 |
| Grand Central Dispatch | 非同期処理・専用キュー |
| Swift Concurrency | MainActor・async/await |
| Xcode | 開発・ビルド・デバッグ |
| Git / GitHub | バージョン管理 |
| TestFlight | ベータテスト |

## 4. システム構成 / Architecture

```mermaid
flowchart TD
    A[MyApp] --> B[ContentView]
    B --> C[CameraManager]
    B --> D[SpeechManager]
    B --> E[PermissionManager]
    B --> F[TutorialView]
    B --> G[PermissionErrorView]
    D --> H[AudioController]
    H --> I[AVAudioEngine]
    D --> J[Speech Framework]
    D -->|Voice Trigger| C
    C --> K[AVFoundation]
    C --> L[Photos Framework]
```

### ファイル構成

| ファイル | 役割 |
|---|---|
| MyApp.swift | アプリケーションのエントリーポイント |
| ContentView.swift | 撮影画面・UI・各Managerの連携 |
| CameraManager.swift | カメラ制御・撮影・ズーム・写真保存 |
| SpeechManager.swift | 音声入力・音声認識・キーワード検出 |
| PermissionManager.swift | アクセス権限の一元管理 |
| TutorialView.swift | 初回チュートリアル・音声認識テスト |
| PermissionErrorView.swift | 権限エラーの表示・復旧 |

## 5. 技術的な工夫 / Technical Highlights

### 5.1 音声認識とキーワード検出

AppleのSpeech Frameworkを使用し、マイクから取得した音声をリアルタイムで認識します。

認識結果に対して、ひらがなからカタカナへの変換、空白や句読点の除去を行い、表記の揺れに対応しています。

### 5.2 オンデバイス音声認識

端末がオンデバイス音声認識に対応している場合、音声認識を端末内で実行するよう設定しています。

非対応の場合は、Appleのネットワーク経由の音声認識が使用される可能性があります。

### 5.3 非同期処理

カメラ制御と音声入力処理に、それぞれ独立したDispatchQueueを使用しています。

時間のかかる処理をメインスレッドから分離し、UIの応答性を維持する設計としています。

### 5.4 音声認識タスクの管理

音声認識タスクの再生成時に世代番号を使用し、古い認識タスクから返されるコールバックを無効化しています。

### 5.5 重複撮影の防止

撮影キーワードの検出後に3秒間のクールダウンを設け、同一の音声認識結果による連続撮影を防止しています。

### 5.6 撮影画像の品質と方向制御

端末が対応する最大静止画解像度を取得し、画質優先の撮影設定を使用しています。

AVCaptureDevice.RotationCoordinatorを利用し、端末の向きに応じた画像の回転制御を行っています。

### 5.7 ユーザーインターフェース

シャッターボタンを設けず、音声を主な撮影インターフェースとしています。

音声認識状態の表示、撮影時の視覚的フィードバック、撮影結果のプレビューによって、ユーザーがアプリの状態を把握できるよう設計しています。

## 6. 性能計測 / Performance

開発時にiPhone 16 Proを使用して撮影処理の性能を計測しました。

| 計測項目 | 代表的な計測結果 |
|---|---|
| 最大静止画解像度 | 4032 × 3024 px |
| 写真データ取得時間 | 約0.98〜1.01秒 |
| 写真保存完了時間 | 約1.14〜1.17秒 |
| 撮影画像データサイズ | 約2.16〜2.84 MB |
| 撮影クールダウン | 3.0秒 |

撮影時間は撮影処理開始時点から計測しており、音声認識に要する時間は含みません。

これらは開発時の代表的な実測値であり、端末や撮影条件によって変動します。

## 7. ビルド方法 / Getting Started

### 開発環境

- macOS
- Xcode
- Swift
- カメラ・マイクを搭載したiOS実機

### セットアップ

1. 本リポジトリをクローンします。
2. VoiceCamera.xcodeprojをXcodeで開きます。
3. Signing & Capabilitiesで自身のDevelopment Teamを設定します。
4. 必要に応じてBundle Identifierを変更します。
5. iPhoneを接続し、ビルド・実行します。
6. 初回チュートリアルに従い、必要なアクセス権限を許可します。

カメラと音声認識の動作確認には実機の使用を推奨します。

## 8. プライバシー / Privacy

- 音声認識は対応端末でオンデバイス処理を使用します。
- アプリ独自のサーバーへの音声・写真データの送信は行いません。
- 音声データをアプリ内のファイルとして保存しません。
- 撮影した写真は端末の写真ライブラリに保存します。
- 写真ライブラリへのアクセスは追加保存用の権限を使用します。
- 外部広告SDKやアクセス解析SDKは使用していません。

詳細は以下をご確認ください。

- [Privacy Policy](https://takumisakaguchi.github.io/hai-cheese-support/privacy.html)
- [Support Page](https://takumisakaguchi.github.io/hai-cheese-support/)

## 9. 今後の改善予定 / Roadmap

- 音声認識エラーからの自動復旧
- 並行処理の安全性のさらなる検証
- キーワード検出のユニットテスト
- 撮影処理のさらなる高速化
- 多言語対応の検討

## 10. ライセンス / License

本プロジェクトはMIT Licenseのもとで公開されています。

詳細は[LICENSE](LICENSE)をご確認ください。

## 11. 開発者 / Author

Takumi Sakaguchi

個人開発を通じて、AI、コンピュータビジョン、エッジコンピューティング、Human-Computer Interaction（HCI）に関する技術を学習しています。

- [GitHub](https://github.com/TakumiSakaguchi)