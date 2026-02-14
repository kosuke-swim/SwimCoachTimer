import AVFoundation
import MediaPlayer
import SwiftUI

/// 音量ボタンの押下を検知して通知するマネージャー
/// NSObjectを継承してKVO（observeValue）に対応
@MainActor
final class VolumeButtonManager: NSObject, ObservableObject {
    /// 音量ボタンが押された時のコールバック
    enum ButtonType {
        case volumeUp
        case volumeDown
    }
    
    /// 短押しコールバック（pressedAt: ボタンが実際に押された時刻）
    var onButtonPressed: ((_ buttonType: ButtonType, _ pressedAt: Date) -> Void)?
    
    /// 長押しコールバック（volumeUpのみ）
    var onButtonLongPressed: ((_ buttonType: ButtonType) -> Void)?
    
    /// 長押し判定を使うかどうかを判断するクロージャ（falseなら即時実行）
    var shouldUseLongPress: (() -> Bool)?
    
    @Published private(set) var isMonitoring = false
    
    private let audioSession = AVAudioSession.sharedInstance()
    private var volumeView: MPVolumeView?
    private var volumeSlider: UISlider?
    private var savedVolume: Float = 0.5
    private var isResettingVolume = false
    
    // 長押し検知用（volumeUpのみ使用）
    private var longPressTimer: Timer?
    private var pendingButtonType: ButtonType?
    private var pendingPressedAt: Date?
    private var isLongPressTriggered = false
    private let longPressDuration: TimeInterval = 0.5
    
    // 長押しリリース検知用デバウンスタイマー
    private var longPressResetTimer: Timer?
    
    /// KVO用のObservation（Swift標準のKVO APIを使用）
    private var volumeObservation: NSKeyValueObservation?
    
    override init() {
        super.init()
    }
    
    deinit {
        // deinitは@MainActorコンテキスト外で呼ばれるため、
        // 同期的にクリーンアップ（KVO observationのinvalidateのみ）
        volumeObservation?.invalidate()
        volumeObservation = nil
    }
    
    /// 音量監視を開始
    func startMonitoring() {
        guard !isMonitoring else { return }
        
        // オーディオセッションのセットアップ
        do {
            try audioSession.setCategory(.playback, options: .mixWithOthers)
            try audioSession.setActive(true)
        } catch {
            print("オーディオセッションのセットアップに失敗: \(error)")
            return
        }
        
        // MPVolumeViewをセットアップ（監視開始時に行う）
        setupVolumeView()
        
        // 音量を中間値に固定（0や1だとこれ以上変化しなくなるため）
        savedVolume = 0.5
        
        // 少し遅延させてから音量を中間値にセット
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.resetVolume(to: 0.5)
        }
        
        // Swift標準のKVO APIで音量変更を監視
        volumeObservation = audioSession.observe(
            \.outputVolume,
            options: [.new, .old]
        ) { [weak self] _, change in
            // @MainActor環境に戻す
            Task { @MainActor [weak self] in
                self?.handleVolumeChange(oldValue: change.oldValue, newValue: change.newValue)
            }
        }
        
        isMonitoring = true
        print("音量ボタン監視開始: 基準音量 = \(savedVolume)")
    }
    
    /// 音量監視を停止
    func stopMonitoring() {
        guard isMonitoring else { return }
        
        volumeObservation?.invalidate()
        volumeObservation = nil
        
        // タイマーをクリーンアップ
        longPressTimer?.invalidate()
        longPressTimer = nil
        longPressResetTimer?.invalidate()
        longPressResetTimer = nil
        
        // VolumeViewを削除
        volumeView?.removeFromSuperview()
        volumeView = nil
        volumeSlider = nil
        
        isMonitoring = false
        print("音量ボタン監視停止")
    }
    
    /// 音量ビューのセットアップ（UIをユーザーに見せないため）
    private func setupVolumeView() {
        // 既存のビューがあれば削除
        volumeView?.removeFromSuperview()
        
        let view = MPVolumeView(frame: CGRect(x: -3000, y: -3000, width: 0, height: 0))
        view.showsRouteButton = false
        view.showsVolumeSlider = true
        view.alpha = 0.01 // 完全に透明だと動作しない場合がある
        
        // UISliderを探して保持（音量リセット用）
        for subview in view.subviews {
            if let slider = subview as? UISlider {
                self.volumeSlider = slider
                break
            }
        }
        
        self.volumeView = view
        
        // ウィンドウに追加
        DispatchQueue.main.async {
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = windowScene.windows.first {
                window.addSubview(view)
                print("MPVolumeView追加完了")
            } else {
                print("ウィンドウが見つかりません")
            }
        }
    }
    
    /// 音量変化を処理
    private func handleVolumeChange(oldValue: Float?, newValue: Float?) {
        // 音量リセット中は無視
        guard !isResettingVolume else { return }
        
        guard let oldVolume = oldValue, let newVolume = newValue else { return }
        
        // 音量が変化していない場合は無視
        guard abs(newVolume - oldVolume) > 0.001 else { return }
        
        let now = Date()
        print("音量変化検知: \(oldVolume) -> \(newVolume)")
        
        // ボタンタイプを判定
        let buttonType: ButtonType = newVolume > oldVolume ? .volumeUp : .volumeDown
        
        switch buttonType {
        case .volumeDown:
            // 下ボタンは即時実行（遅延なし）
            onButtonPressed?(.volumeDown, now)
            
        case .volumeUp:
            // 長押し判定が不要な場合は即時実行（タイマー停止中など）
            if shouldUseLongPress?() == false {
                onButtonPressed?(.volumeUp, now)
                resetVolume(to: savedVolume)
                return
            }
            
            // 上ボタンは長押し判定あり
            if isLongPressTriggered {
                // 長押し確定後のリピートイベント → undoは実行済みなので無視
                // ただしリリース検知用デバウンスタイマーをリセット
                longPressResetTimer?.invalidate()
                longPressResetTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.isLongPressTriggered = false
                        print("長押しリリース検知: isLongPressTriggered をリセット")
                    }
                }
            } else if longPressTimer != nil, pendingButtonType == .volumeUp {
                // リピートイベント到着 = 長押し確定
                longPressTimer?.invalidate()
                longPressTimer = nil
                isLongPressTriggered = true
                
                print("長押し検知: volumeUp")
                onButtonLongPressed?(.volumeUp)
                
                pendingButtonType = nil
                pendingPressedAt = nil
                
                // リリース検知用デバウンスタイマー開始
                longPressResetTimer?.invalidate()
                longPressResetTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.isLongPressTriggered = false
                        print("長押しリリース検知: isLongPressTriggered をリセット")
                    }
                }
            } else {
                // 初回イベント: タイマー開始
                longPressTimer?.invalidate()
                pendingButtonType = .volumeUp
                pendingPressedAt = now
                isLongPressTriggered = false
                
                // タイマー満了 = リピートなし = 短押し
                longPressTimer = Timer.scheduledTimer(withTimeInterval: longPressDuration, repeats: false) { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.handleShortPress()
                    }
                }
            }
        }
        
        // 音量を元に戻す
        resetVolume(to: savedVolume)
    }
    
    /// 短押しを処理（タイマー満了 = リピートなし）
    private func handleShortPress() {
        guard let buttonType = pendingButtonType, let pressedAt = pendingPressedAt else { return }
        
        print("短押し検知: \(buttonType)")
        onButtonPressed?(buttonType, pressedAt)
        
        // クリーンアップ
        longPressTimer = nil
        longPressResetTimer?.invalidate()
        longPressResetTimer = nil
        pendingButtonType = nil
        pendingPressedAt = nil
        isLongPressTriggered = false
    }
    
    /// 音量を元の値に戻す（ユーザーの音量設定を変えないため）
    private func resetVolume(to value: Float) {
        isResettingVolume = true
        
        // MPVolumeViewのスライダーを使って音量を設定
        if let slider = volumeSlider {
            slider.setValue(value, animated: false)
            slider.sendActions(for: .valueChanged)
        }
        
        // 少し遅延させてフラグをリセット
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 150_000_000) // 0.15秒
            self?.isResettingVolume = false
        }
    }
    
    /// 現在の音量を保存音量として更新
    func updateSavedVolume() {
        savedVolume = audioSession.outputVolume
    }
}
