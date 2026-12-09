# はいチーズ — 技術仕様書

## 1. システム概要

本アプリは、リアルタイム音声認識とカメラ制御を組み合わせたiOS向けハンズフリーカメラアプリである。

AppleのSpeech Frameworkを利用して日本語音声を認識し、特定のキーワードを検出した際にAVFoundationによる写真撮影を実行する。

### 設計方針

- 音声による自然なユーザーインタラクション
- 撮影時の身体的操作の最小化
- 対応端末におけるオンデバイス処理
- UIとデバイス制御の責務分離
- 非同期処理によるUI応答性の維持
- 必要最小限のアクセス権限
- 外部バックエンドを必要としないシステム構成

## 2. システムアーキテクチャ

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
    D --> J[SFSpeechRecognizer]
    D -->|onTrigger| C
    C --> K[AVCaptureSession]
    C --> L[AVCapturePhotoOutput]
    C --> M[PHPhotoLibrary]
    K --> N[CameraPreview]
```

UI層、機能管理層、Apple標準フレームワークを分離した構成とする。

## 3. コンポーネント設計

### 3.1 MyApp

アプリケーションのエントリーポイント。

- SwiftUI Appプロトコルの実装
- WindowGroupの生成
- ContentViewの表示

### 3.2 ContentView

アプリケーションのUIおよび各コンポーネントの連携を担当する。

- @StateObjectによるManagerの保持
- 撮影画面の表示
- チュートリアル画面への分岐
- 権限エラー画面への分岐
- 音声認識と撮影処理の連携
- アプリのライフサイクル管理
- 撮影結果のプレビュー

### 3.3 CameraManager

カメラデバイスの制御を担当する。

主要API：

- AVCaptureSession
- AVCaptureDevice
- AVCaptureDeviceInput
- AVCapturePhotoOutput
- AVCapturePhotoCaptureDelegate
- AVCaptureDevice.RotationCoordinator
- PHPhotoLibrary

主要メソッド：

| メソッド | 役割 |
|---|---|
| startCamera() | カメラの起動 |
| configureAndStart() | カメラセッションの構成 |
| stopCamera() | カメラの停止 |
| setZoom() | ズーム倍率の変更 |
| capturePhoto() | 写真撮影の開始 |
| savePhoto() | 写真ライブラリへの保存 |
| updateLastCapturedImage() | 撮影画像のUIへの反映 |

### 3.4 SpeechManager

音声認識および撮影キーワードの検出を担当する。

主要API：

- SFSpeechRecognizer
- SFSpeechAudioBufferRecognitionRequest
- SFSpeechRecognitionTask

主要メソッド：

| メソッド | 役割 |
|---|---|
| startListening() | 音声認識の開始 |
| beginRecognition() | 認識セッションの構成 |
| startRecognitionTask() | 音声認識タスクの生成 |
| checkTrigger() | 撮影キーワードの検出 |
| restartRecognition() | 音声認識の再開 |
| stopListening() | 音声認識の停止 |
| cleanUpRecognition() | 認識タスクの後処理 |

### 3.5 AudioController

SpeechManager.swift内に定義された音声入力専用クラス。

- AVAudioSessionの設定
- AVAudioEngineの起動・停止
- マイク入力の取得
- オーディオバッファの音声認識リクエストへの追加
- 専用DispatchQueueによる音声処理

### 3.6 PermissionManager

アプリケーションに必要なアクセス権限を一元管理する。

管理対象：

- カメラ
- マイク
- 音声認識
- 写真ライブラリへの追加保存

各権限について、未確認、許可、拒否、制限の状態を管理する。

### 3.7 TutorialView

初回起動時のオンボーディングを担当する。

1. アプリの概要説明
2. アクセス権限の説明と取得
3. 音声認識の動作テスト

チュートリアル中は撮影を実行しない。

### 3.8 PermissionErrorView

必要なアクセス権限が取得できていない場合の復旧画面。

- 不足している権限の表示
- 未確認の権限の取得
- iOS設定画面への遷移
- 権限状態の再確認

## 4. 音声認識パイプライン

```mermaid
flowchart TD
    A[Microphone] --> B[AVAudioEngine]
    B --> C[Audio Buffer]
    C --> D[SFSpeechAudioBufferRecognitionRequest]
    D --> E[SFSpeechRecognizer]
    E --> F[Partial Transcription]
    F --> G[Text Normalization]
    G --> H{Keyword Detected?}
    H -->|No| F
    H -->|Yes| I{Tutorial Mode?}
    I -->|Yes| J[Tutorial Success]
    I -->|No| K{Cooldown Check}
    K -->|Passed| L[Photo Capture Trigger]
    K -->|Not Passed| F
    L --> M[Restart Recognition after 3s]
    M --> B
```

### 4.1 音声入力

AVAudioEngineを使用してマイク入力を取得する。

| パラメータ | 設定値 |
|---|---|
| 音声認識言語 | ja-JP |
| オーディオバッファサイズ指定値 | 1024 frames |
| Audio Session Category | record |
| Audio Session Mode | measurement |
| 部分認識結果 | 有効 |

部分認識結果を利用することで、発話全体の認識完了を待たずに撮影キーワードを検出できる。

### 4.2 オンデバイス音声認識

supportsOnDeviceRecognitionによって端末の対応状況を確認する。

対応端末ではrequiresOnDeviceRecognitionをtrueに設定する。

非対応端末ではAppleのネットワーク経由の音声認識が使用される可能性がある。

独自の音声認識モデルの学習や外部AI APIとの連携は行っていない。

### 4.3 テキスト正規化

認識結果に対して以下の処理を行う。

- ひらがなからカタカナへの変換
- 半角・全角スペースの除去
- 句読点の除去
- 感嘆符の除去

変換例：

| 認識結果 | 正規化後 |
|---|---|
| はいチーズ | ハイチーズ |
| はい、チーズ | ハイチーズ |
| ハイ チーズ！ | ハイチーズ |

正規化後の文字列に「ハイチーズ」が含まれているかを判定する。

### 4.4 クールダウン制御

撮影キーワード検出後に3秒間のクールダウンを設定する。

認識結果の重複による意図しない連続撮影を抑制する。

撮影トリガー発行後は認識タスクを終了し、クールダウン経過後に再生成する。

### 4.5 認識タスクの世代管理

generationという整数値を使用して認識セッションを管理する。

認識タスクの終了時に世代番号を更新し、コールバック実行時に現在の世代番号と比較する。

これにより、終了済みの認識タスクから返される古い非同期処理結果を無効化する。

## 5. カメラ処理パイプライン

```mermaid
flowchart TD
    A[Voice Trigger] --> B[Capture State Check]
    B --> C[Photo Settings]
    C --> D[Rotation and Mirroring]
    D --> E[AVCapturePhotoOutput]
    E --> F[Photo Capture Delegate]
    F --> G[Image Data]
    G --> H[PHPhotoLibrary]
    H --> I[Save Completion]
    I --> J[Thumbnail Update]
    I --> K[Capture State Reset]
```

### 5.1 カメラ設定

| 項目 | 設定 |
|---|---|
| カメラ位置 | Front |
| カメラ種類 | Built-in Wide Angle Camera |
| Session Preset | photo |
| 撮影解像度 | 対応する最大静止画解像度 |
| 画質優先設定 | quality |
| ハードウェアフラッシュ | off |
| ミラー撮影 | 対応時に有効 |

### 5.2 ズーム制御

AVCaptureDevice.videoZoomFactorを使用する。

| 項目 | 設定 |
|---|---|
| 初期倍率 | 1.0x |
| 倍率ボタン | 1.0x / 1.5x / 2.0x |
| アプリ側最大倍率 | 3.0x |
| ピンチ感度係数 | 0.5 |

ピンチ操作では、ジェスチャー開始時の倍率を基準として以下の計算を行う。

newZoom = baseZoom × magnification^0.5

端末が対応するズーム範囲とアプリ側の上限によって倍率を制限する。

### 5.3 撮影方向制御

AVCaptureDevice.RotationCoordinatorを利用して撮影時の端末方向に対応する。

取得した回転角度をAVCaptureConnectionに設定することで、保存画像の方向を調整する。

### 5.4 撮影結果の保存

AVCapturePhotoCaptureDelegateによって撮影結果を受け取る。

fileDataRepresentation()によって写真データを取得し、PHPhotoLibraryを使用して写真ライブラリに保存する。

保存成功後にサムネイルを更新する。

写真ライブラリへのアクセスにはaddOnly権限を使用する。

## 6. 非同期処理設計

カメラ処理と音声入力処理に独立したシリアルDispatchQueueを使用する。

```mermaid
flowchart TD
    A[Main Actor