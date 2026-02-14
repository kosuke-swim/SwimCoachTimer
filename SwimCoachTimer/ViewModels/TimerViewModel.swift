import Foundation
import Combine

/// タイマー制御とタイム計測を管理するViewModel
@MainActor
class TimerViewModel: ObservableObject {
    // MARK: - Published Properties
    
    /// 練習設定
    @Published var settings: PracticeSettings
    
    /// タイマーが動作中かどうか
    @Published private(set) var isRunning = false
    
    /// 現在のサークル内経過時間（秒）
    @Published private(set) var elapsedTime: TimeInterval = 0
    
    /// 現在の本数（1始まり）- 画面表示用
    @Published private(set) var currentDisplayLap = 1
    
    /// 計測待ちキュー
    @Published private(set) var pendingMeasurements: [PendingMeasurement] = []
    
    /// 計測タイムの記録
    @Published private(set) var records: [LapRecord] = []
    
    /// 気泡エフェクトのトリガー（値が変わるたびに気泡が発生）
    @Published private(set) var bubbleTrigger: Int = 0
    
    // MARK: - Private Properties
    
    private var timer: Timer?
    private var currentLapStartTime: Date?
    
    /// 停止時の経過時間を保存
    private var savedElapsedTime: TimeInterval = 0
    
    /// 各本のスタート時刻を保存
    private var lapStartTimes: [Int: Date] = [:]
    
    // MARK: - Computed Properties
    
    /// 残り時間（秒）
    var remainingTime: TimeInterval {
        max(0, Double(settings.circleTime) - elapsedTime)
    }
    
    /// タイマー表示用のフォーマット済み文字列
    var formattedElapsedTime: String {
        let totalSeconds = Int(elapsedTime)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        let hundredths = Int((elapsedTime - Double(totalSeconds)) * 100)
        return String(format: "%d:%02d.%02d", minutes, seconds, hundredths)
    }
    
    /// 残り時間のフォーマット済み文字列
    var formattedRemainingTime: String {
        let totalSeconds = Int(remainingTime)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    /// 次の計測対象
    var nextMeasurement: PendingMeasurement? {
        pendingMeasurements.first
    }
    
    /// 未計測の残り人数
    var pendingCount: Int {
        pendingMeasurements.count
    }
    
    /// 前の本で未計測がある場合のその本数
    var previousLapWithPending: Int? {
        guard let first = pendingMeasurements.first else { return nil }
        return first.lapNumber < currentDisplayLap ? first.lapNumber : nil
    }
    
    /// 前の本の未計測人数
    var previousLapPendingCount: Int {
        guard let prevLap = previousLapWithPending else { return 0 }
        return pendingMeasurements.filter { $0.lapNumber == prevLap }.count
    }
    
    /// 全本数が完了したかどうか
    var isCompleted: Bool {
        currentDisplayLap > settings.lapCount && pendingMeasurements.isEmpty
    }
    
    /// 全サークルが終了したかどうか（まだ計測待ちがある可能性あり）
    var allLapsStarted: Bool {
        currentDisplayLap > settings.lapCount
    }
    
    // MARK: - Initialization
    
    init(settings: PracticeSettings) {
        self.settings = settings
    }
    
    // MARK: - Timer Control
    
    /// タイマーを開始する
    /// - Parameter pressedAt: ボタンが実際に押された時刻（長押し判定の遅延を補正するため）
    func start(pressedAt: Date = Date()) {
        guard !isRunning else { return }
        
        isRunning = true
        
        // 初回起動の場合のみ初期化処理
        if currentLapStartTime == nil {
            // ボタンが押された時刻をスタート時刻として使用（遅延補正）
            currentLapStartTime = pressedAt
            lapStartTimes[currentDisplayLap] = currentLapStartTime
            savedElapsedTime = 0
            
            // 最初の本の計測待ちを追加
            addPendingMeasurementsForLap(currentDisplayLap, startTime: currentLapStartTime!)
        } else {
            // 停止後の再開：スタート時刻を調整して、停止時の経過時間から再開
            currentLapStartTime = pressedAt.addingTimeInterval(-savedElapsedTime)
        }
        
        let newTimer = Timer(timeInterval: 0.01, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateTimer()
            }
        }
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }
    
    /// タイマーを停止する
    func stop() {
        // 停止時の経過時間を保存
        savedElapsedTime = elapsedTime
        
        isRunning = false
        timer?.invalidate()
        timer = nil
    }
    
    /// タイマーをリセットする
    func reset() {
        stop()
        elapsedTime = 0
        savedElapsedTime = 0
        currentDisplayLap = 1
        pendingMeasurements = []
        records = []
        currentLapStartTime = nil
        lapStartTimes = [:]
    }
    
    /// タイマーを更新する
    private func updateTimer() {
        guard let startTime = currentLapStartTime else { return }
        
        elapsedTime = Date().timeIntervalSince(startTime)
        
        // サークル時間を超えたら次の本数へ
        if elapsedTime >= Double(settings.circleTime) {
            advanceToNextLap()
        }
    }
    
    /// 次の本数へ進む
    private func advanceToNextLap() {
        currentDisplayLap += 1
        currentLapStartTime = Date()
        // elapsedTimeはリセットしない（停止時の時間を保持）
        
        // 全サークル終了チェック
        if currentDisplayLap > settings.lapCount {
            // まだ計測待ちがあればタイマーは継続
            if pendingMeasurements.isEmpty {
                stop()
            }
            return
        }
        
        // 新しい本のスタート時刻を記録
        lapStartTimes[currentDisplayLap] = currentLapStartTime
        
        // 新しい本の計測待ちを追加
        addPendingMeasurementsForLap(currentDisplayLap, startTime: currentLapStartTime!)
    }
    
    /// 指定した本の計測待ちをキューに追加
    private func addPendingMeasurementsForLap(_ lap: Int, startTime: Date) {
        for row in 1...settings.numberOfRows {
            let peopleInThisRow = settings.peopleInRow(row)
            for course in 1...peopleInThisRow {
                let pending = PendingMeasurement(
                    lapNumber: lap,
                    rowNumber: row,
                    courseNumber: course,
                    lapStartTime: startTime
                )
                pendingMeasurements.append(pending)
            }
        }
    }
    
    // MARK: - Time Recording
    
    /// タイムを計測する
    func recordTime() {
        guard isRunning || !pendingMeasurements.isEmpty else { return }
        guard let pending = pendingMeasurements.first else { return }
        
        // 計測待ちから削除
        pendingMeasurements.removeFirst()
        
        // その本のスタート時刻からの経過時間を計算
        let rawTime = Date().timeIntervalSince(pending.lapStartTime)
        
        // ウェーブ補正: 列番号 × ウェーブ時間を引く（1列目は補正なし）
        let waveCorrection = Double((pending.rowNumber - 1) * settings.waveInterval)
        let correctedTime = max(0, rawTime - waveCorrection)
        
        let record = LapRecord(
            lapNumber: pending.lapNumber,
            rowNumber: pending.rowNumber,
            rawTime: rawTime,
            correctedTime: correctedTime
        )
        
        records.append(record)
        
        // 気泡エフェクトをトリガー
        bubbleTrigger += 1
        
        // 全計測完了＆全サークル終了ならタイマー停止
        if pendingMeasurements.isEmpty && allLapsStarted {
            stop()
        }
    }
    
    /// 現在の本数の記録を取得
    var currentLapRecords: [LapRecord] {
        records.filter { $0.lapNumber == currentDisplayLap }
    }
    
    /// 全記録を本数でグループ化して取得
    var recordsByLap: [Int: [LapRecord]] {
        Dictionary(grouping: records, by: { $0.lapNumber })
    }
    
    // MARK: - Undo
    
    /// 最後の記録を削除してアンドゥする
    func undoLastRecord() {
        guard let lastRecord = records.last else { return }
        
        // 記録を削除
        records.removeLast()
        
        // 計測待ちキューに戻す
        guard let lapStartTime = lapStartTimes[lastRecord.lapNumber] else { return }
        
        let pending = PendingMeasurement(
            lapNumber: lastRecord.lapNumber,
            rowNumber: lastRecord.rowNumber,
            courseNumber: 1,
            lapStartTime: lapStartTime
        )
        
        // キューの先頭に挿入（次の記録対象にする）
        pendingMeasurements.insert(pending, at: 0)
        
        print("アンドゥ: \(lastRecord.lapNumber)本目-\(lastRecord.rowNumber)列 (\(lastRecord.formattedTime))")
    }
}
