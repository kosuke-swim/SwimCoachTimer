import Foundation

/// 計測タイムを保持するモデル
struct LapRecord: Identifiable {
    let id = UUID()
    
    /// 本数（何本目か）
    let lapNumber: Int
    
    /// 列番号（1始まり）
    let rowNumber: Int
    
    /// 生タイム（ボタン押下時のサークル経過時間、秒）
    let rawTime: TimeInterval
    
    /// ウェーブ補正後のタイム（秒）
    let correctedTime: TimeInterval
    
    /// タイムを "分:秒.ミリ秒" 形式でフォーマット
    var formattedTime: String {
        formatTime(correctedTime)
    }
    
    /// 生タイムをフォーマット
    var formattedRawTime: String {
        formatTime(rawTime)
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let totalSeconds = Int(time)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        let hundredths = Int((time - Double(totalSeconds)) * 100)
        
        if minutes > 0 {
            return String(format: "%d:%02d.%02d", minutes, seconds, hundredths)
        } else {
            return String(format: "%d.%02d", seconds, hundredths)
        }
    }
}
