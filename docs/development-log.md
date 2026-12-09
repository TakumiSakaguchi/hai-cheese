# はいチーズ — 開発記録 / Development Log

## 1. プロジェクト概要

- 開発開始：2026年12月3日
- 開発形態：個人開発
- 対象プラットフォーム：iOS
- 開発言語：Swift
- 主な動作確認端末：iPhone 16 Pro
- 開発環境：macOS / Xcode
- バージョン管理：Git / GitHub

## 2. 開発目的

「はいチーズ」という音声だけで写真を撮影できるカメラアプリを開発する。

ユーザーがスマートフォンを直接操作する必要性を減らし、音声を利用した自然なユーザーインタラクションを実現する。

また、本プロジェクトを通じて以下の技術の習得を目指した。

- iOSネイティブアプリ開発
- カメラ・マイクなどのハードウェア制御
- オンデバイスAI機能の活用
- リアルタイムデータ処理
- 非同期処理と状態管理
- UI/UX設計
- アプリのテスト・配信
- ソフトウェアの公開とドキュメント管理

## 3. 開発フェーズ

### Phase 1：開発環境の構築

Xcodeで新規iOSアプリプロジェクトを作成した。

実施内容：

- SwiftUIプロジェクトの作成
- Gitリポジトリの初期化
- コード署名の設定
- iPhone実機へのビルドと動作確認

関連コミット：

- `7853f7f` Initial Commit

### Phase 2：カメラ機能の実装

AVFoundationを利用して前面カメラの映像を取得し、SwiftUI上にリアルタイムプレビューを表示した。

実施内容：

- AVCaptureSessionの構成
- 前面カメラの選択
- AVCaptureVideoPreviewLayerによる映像表示
- カメラの対応解像度・ズーム範囲の調査
- AVCapturePhotoOutputによる写真撮影
- Photos Frameworkによる写真保存

動作確認端末では最大4032 × 3024 pxの静止画撮影に対応していることを確認した。

関連コミット：

- `533bc47` Add front camera preview and capability inspection
- `90d69e4` Add photo capture and photo library saving

### Phase 3：音声認識機能の実装

AppleのSpeech FrameworkとAVAudioEngineを使用して、リアルタイム音声認識を実装した。

実施内容：

- マイクからの音声入力
- 日本語音声認識
- 部分認識結果の取得
- 撮影キーワードの検出
- オンデバイス音声認識の設定
- 音声認識結果と撮影処理の連携

課題：

音声認識結果には表記の揺れがあり、同一の発話でも異なる文字列として認識される場合がある。

対応：

- ひらがなからカタカナへの変換
- 空白や句読点などの除去
- 正規化した文字列によるキーワード検出
- クールダウンによる重複撮影の抑制

関連コミット：

- `f2d8acb` Add on-device voice-triggered photo capture

### Phase 4：性能計測と非同期処理

撮影処理開始から写真データ取得、写真ライブラリへの保存完了までの時間を計測した。

計測にはProcessInfo.processInfo.systemUptimeを使用した。

代表的な計測結果：

| 項目 | 計測結果 |
|---|---|
| 写真データ取得 | 約0.98〜1.01秒 |
| 写真保存完了 | 約1.14〜1.17秒 |
| 写真データサイズ | 約2.16〜2.84 MB |

課題：

カメラやオーディオセッションの処理をメインスレッドで実行すると、UIの応答性に影響する可能性がある。

対応：

- カメラ制御用の専用DispatchQueue
- 音声入力処理用の専用DispatchQueue
- UI更新とハードウェア制御の分離

関連コミット：

- `eddbbe2` Add photo library saving and capture latency measurement
- `f7ce8b2` Move audio session processing to background queue

### Phase 5：UI/UXの改善

音声撮影に特化したユーザーインターフェースを設計した。

実施内容：

- 手動シャッターボタンの廃止
- 音声認識状態のインジケーター
- ズーム倍率ボタン
- ピンチジェスチャーによるズーム
- 撮影時の画面フラッシュ
- 撮影画像のサムネイル表示
- 写真プレビュー画面
- カメラプレビュー領域の拡大

課題：

ピンチジェスチャーによるズーム倍率の変化が敏感で、細かい倍率調整が難しかった。

対応：

ジェスチャー開始時のズーム倍率を保持し、倍率変化に感度係数0.5を適用した。

newZoom = baseZoom × magnification^0.5

これにより、急激な倍率変化を抑制した。

関連コミット：

- `abbe50c` Implement camera zoom and voice-only camera UI
- `ec600a6` Complete VoiceCamera v1.0

### Phase 6：画像方向と音声認識の改善

端末の向きに応じて写真が適切な方向で保存されるよう改善した。

実施内容：

- AVCaptureDevice.RotationCoordinatorの利用
- 横向き撮影時の保存画像の確認
- 音声認識開始処理の改善
- 不要な診断ログの削減
- 音声認識タスクの再生成と状態管理

関連コミット：

- `39fc32a` Fix photo orientation and expand camera preview
- `6a48935` Refine speech recognition startup and remove diagnostic logs

### Phase 7：オンボーディングと権限管理

初めて利用するユーザーが迷わず撮影を開始できるよう、チュートリアルを実装した。

実施内容：

- アプリの利用方法の説明
- 必要なアクセス権限の説明
- 音声認識の動作テスト
- チュートリアル完了状態の永続化
- PermissionManagerによる権限管理の一元化
- 権限エラー画面の実装
- iOS設定画面への遷移

また、Swift Concurrencyに関連する警告への対応を実施した。

関連コミット：

- `a8b38c6` Add onboarding tutorial with voice recognition test
- `7f7766a` Resolve concurrency warnings and update project settings
- `8466a1a` Add centralized permission management and recovery UI

### Phase 8：TestFlightとApp Storeへの配信準備

開発したアプリを実際に配信するため、Appleのアプリ配信プロセスを進めた。

実施内容：

- App Store Connectへのアプリ登録
- アーカイブとビルドのアップロード
- アプリ紹介画像の作成
- プライバシーポリシーの作成
- サポートページの作成
- GitHub Pagesによるサポートサイトの公開
- 輸出コンプライアンスの設定
- TestFlightによるベータ配信
- 実機でのベータ版インストールと動作確認
- App Store審査への提出

App Store審査では追加の確認事項が発生したため、初回起動時のチュートリアルや音声撮影の動作を示す動画を作成し、説明文とともに提出した。

関連コミット：

- `dafa9c2` Add privacy policy and support links, configure export compliance

2026年12月9日時点では、一般公開に向けた審査対応を進めている。

### Phase 9：ソースコードの公開準備

開発成果を他の開発者が参照できるよう、GitHubでのソースコード公開準備を開始した。

実施内容：

- GitHubリポジトリの作成
- ローカルリポジトリとの接続設定
- .gitignoreの作成
- Xcodeユーザー固有設定の追跡解除
- ソースコードのレビュー
- 過去のコミット履歴に対する秘密情報のキーワード検索
- 日本語版・英語版READMEの作成
- システムアーキテクチャの文書化
- 開発記録の整理

関連コミット：

- `b3654ab` chore: Add gitignore and exclude Xcode user settings

## 4. 開発を通じて得た技術的知識

| 分野 | 学習・実践内容 |
|---|---|
| Swift | クラス、プロトコル、クロージャ、デリゲート |
| SwiftUI | 宣言的UI、状態管理、ジェスチャー |
| AVFoundation | カメラ・マイク制御、撮影セッション |
| Speech Framework | リアルタイム音声認識、部分認識結果 |
| Edge AI | Apple標準のオンデバイス音声認識の活用 |
| 非同期処理 | DispatchQueue、MainActor、Task |
| データ管理 | 写真保存、AppStorage |
| UI/UX | 音声インターフェース、視覚的フィードバック |
| 性能評価 | 撮影処理の遅延時間計測 |
| セキュリティ | アクセス権限、秘密情報管理 |
| Dev Tools | Xcode、Git、GitHub |
| Distribution | TestFlight、App Store Connect |
| Documentation | Markdown、Mermaid、技術仕様書 |

## 5. 開発における生成AIの活用

本プロジェクトでは、生成AIを開発支援および技術学習のために活用した。

主な活用内容：

- 要件定義と設計方針の検討
- SwiftおよびApple標準フレームワークの学習
- コードの実装支援
- エラーや警告の原因調査
- UI/UXの改善案の検討
- ソースコードレビュー
- 技術ドキュメントの作成支援
- アプリ配信手順の確認

実機での動作確認、仕様の決定、操作性の評価、改善方針の選択を行いながら開発を進めた。

## 6. 振り返り

本プロジェクトを通じて、単一の機能を実装するだけでなく、複数のフレームワークを連携させ、ユーザーが実際に利用できるアプリケーションとして構築する経験を得た。

特に、音声認識、カメラ制御、非同期処理、ユーザーインターフェース、アクセス権限管理を統合することが重要な学習機会となった。

今後は本プロジェクトで得た知識を、コンピュータビジョン、エッジAI、スポーツテクノロジー、Human-Computer Interaction（HCI）に関連するアプリケーション開発にも応用していく。

## 7. 今後の課題

- 音声認識の長時間動作に関する検証
- 音声認識エラーからの自動復旧
- 撮影処理の高速化
- 並行処理の安全性検証
- 自動テストの導入
- 複数端末での性能評価
- ユーザーフィードバックに基づくUI/UX改善
- 多言語対応の検討

---

Author: Takumi Sakaguchi

Last updated: 2026-12-09