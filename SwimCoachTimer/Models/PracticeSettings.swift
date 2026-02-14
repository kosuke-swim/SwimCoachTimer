import Foundation

/// 練習設定を保持するモデル
struct PracticeSettings {
    /// サークル時間（秒）
    var circleTime: Int = 60
    
    /// 本数
    var lapCount: Int = 10
    
    /// ウェーブ時間（秒）
    var waveInterval: Int = 5
    
    /// 練習人数
    var numberOfPeople: Int = 12
    
    /// コース数
    var numberOfCourses: Int = 3
    
    /// 列数（自動計算）
    var numberOfRows: Int {
        guard numberOfCourses > 0 else { return 0 }
        return Int(ceil(Double(numberOfPeople) / Double(numberOfCourses)))
    }
    
    /// 各列の人数配列（スマート分散）
    /// 例: 13人3コース → [3, 3, 3, 2, 2]
    var rowDistribution: [Int] {
        guard numberOfCourses > 0, numberOfPeople > 0 else { return [] }
        
        let fullRows = numberOfPeople / numberOfCourses  // フル人数の列数
        let remainder = numberOfPeople % numberOfCourses  // 余り
        
        if remainder == 0 {
            // 割り切れる場合: 全列同じ人数
            return Array(repeating: numberOfCourses, count: fullRows)
        }
        
        if fullRows == 0 {
            // コース数より人数が少ない場合: 1列のみ
            return [numberOfPeople]
        }
        
        // 余りがある場合: 最後のフル列(courses人) + 余り(remainder人)を2列に分配
        let splitTotal = numberOfCourses + remainder
        let splitFirst = Int(ceil(Double(splitTotal) / 2.0))
        let splitSecond = splitTotal - splitFirst
        
        var distribution = Array(repeating: numberOfCourses, count: fullRows - 1)
        distribution.append(splitFirst)
        distribution.append(splitSecond)
        
        return distribution
    }
    
    /// 指定列の人数を返す（1始まり）
    func peopleInRow(_ row: Int) -> Int {
        let dist = rowDistribution
        guard row >= 1, row <= dist.count else { return 0 }
        return dist[row - 1]
    }
}
