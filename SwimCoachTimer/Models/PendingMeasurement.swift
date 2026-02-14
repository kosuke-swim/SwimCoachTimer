import Foundation

/// 計測待ちの人を表すモデル
struct PendingMeasurement: Identifiable {
    let id = UUID()
    
    /// 本数（1始まり）
    let lapNumber: Int
    
    /// 列番号（1始まり）
    let rowNumber: Int
    
    /// コース番号（1始まり）
    let courseNumber: Int
    
    /// この本のスタート時刻
    let lapStartTime: Date
}
