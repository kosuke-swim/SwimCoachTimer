import SwiftUI

// MARK: - 設定値の履歴管理

/// 設定値の履歴を管理するヘルパー
class SettingsHistory {
    static let shared = SettingsHistory()
    
    private let defaults = UserDefaults.standard
    private let maxHistory = 3
    
    /// 履歴を取得
    func getHistory(forKey key: String) -> [Int] {
        return defaults.array(forKey: "history_\(key)") as? [Int] ?? []
    }
    
    /// 時間履歴を取得（分・秒ペア）
    func getTimeHistory(minutesKey: String, secondsKey: String) -> [(minutes: Int, seconds: Int)] {
        let mins = defaults.array(forKey: "history_\(minutesKey)") as? [Int] ?? []
        let secs = defaults.array(forKey: "history_\(secondsKey)") as? [Int] ?? []
        let count = min(mins.count, secs.count)
        return (0..<count).map { (minutes: mins[$0], seconds: secs[$0]) }
    }
    
    /// 履歴に値を追加（重複排除、最大3件）
    func addToHistory(value: Int, forKey key: String) {
        var history = getHistory(forKey: key)
        history.removeAll { $0 == value }
        history.insert(value, at: 0)
        if history.count > maxHistory {
            history = Array(history.prefix(maxHistory))
        }
        defaults.set(history, forKey: "history_\(key)")
    }
    
    /// 時間履歴を追加（分・秒ペアで保存、重複排除）
    func addTimeHistory(minutes: Int, seconds: Int, minutesKey: String, secondsKey: String) {
        var mins = defaults.array(forKey: "history_\(minutesKey)") as? [Int] ?? []
        var secs = defaults.array(forKey: "history_\(secondsKey)") as? [Int] ?? []
        
        let count = min(mins.count, secs.count)
        var indicesToRemove: [Int] = []
        for i in 0..<count {
            if mins[i] == minutes && secs[i] == seconds {
                indicesToRemove.append(i)
            }
        }
        for i in indicesToRemove.reversed() {
            mins.remove(at: i)
            secs.remove(at: i)
        }
        
        mins.insert(minutes, at: 0)
        secs.insert(seconds, at: 0)
        
        if mins.count > maxHistory {
            mins = Array(mins.prefix(maxHistory))
            secs = Array(secs.prefix(maxHistory))
        }
        
        defaults.set(mins, forKey: "history_\(minutesKey)")
        defaults.set(secs, forKey: "history_\(secondsKey)")
    }
    
    /// 全設定を一括で履歴に保存
    func saveCurrentSettings(
        lapCount: Int,
        numberOfPeople: Int,
        numberOfCourses: Int,
        circleMinutes: Int,
        circleSeconds: Int,
        waveMinutes: Int,
        waveSeconds: Int
    ) {
        addToHistory(value: lapCount, forKey: "lapCount")
        addToHistory(value: numberOfPeople, forKey: "numberOfPeople")
        addToHistory(value: numberOfCourses, forKey: "numberOfCourses")
        addTimeHistory(minutes: circleMinutes, seconds: circleSeconds, minutesKey: "circleMinutes", secondsKey: "circleSeconds")
        addTimeHistory(minutes: waveMinutes, seconds: waveSeconds, minutesKey: "waveMinutes", secondsKey: "waveSeconds")
    }
}

/// 練習設定画面 - Neumorphism Light Design
struct SettingsView: View {
    // サークル時間は分と秒で管理（永続化）
    @AppStorage("circleMinutes") private var circleMinutes = 1
    @AppStorage("circleSeconds") private var circleSeconds = 0
    
    // ウェーブ時間も分と秒で管理（永続化）
    @AppStorage("waveMinutes") private var waveMinutes = 0
    @AppStorage("waveSeconds") private var waveSeconds = 5
    
    // その他はInt型で管理（永続化）
    @AppStorage("lapCount") private var lapCount = 10
    @AppStorage("numberOfPeople") private var numberOfPeople = 12
    @AppStorage("numberOfCourses") private var numberOfCourses = 3
    
    // ピッカー表示状態
    @State private var showingCircleTimePicker = false
    @State private var showingWavePicker = false
    @State private var showingLapCountPicker = false
    @State private var showingPeoplePicker = false
    @State private var showingCoursesPicker = false
    @State private var showingRowDetail = false
    
    // ニューモフィズム配色
    private let backgroundColor = Color(hex: "E0E5EC")
    private let accentColor = Color(hex: "489CC1")
    
    /// サークル時間（秒）
    private var circleTimeInSeconds: Int {
        circleMinutes * 60 + circleSeconds
    }
    
    /// ウェーブ時間（秒）
    private var waveIntervalInSeconds: Int {
        waveMinutes * 60 + waveSeconds
    }
    
    /// 現在の設定からPracticeSettingsを生成（分散計算用）
    private var currentSettings: PracticeSettings {
        PracticeSettings(
            numberOfPeople: numberOfPeople,
            numberOfCourses: numberOfCourses
        )
    }
    
    /// 列数（自動計算）
    private var numberOfRows: Int {
        currentSettings.numberOfRows
    }
    
    /// 列配置（スマート分散）
    private var rowDistribution: [Int] {
        currentSettings.rowDistribution
    }
    
    /// 設定が有効かどうか
    private var isValid: Bool {
        circleTimeInSeconds > 0 &&
        lapCount > 0 &&
        waveIntervalInSeconds >= 0 &&
        numberOfPeople > 0 &&
        numberOfCourses > 0
    }
    
    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // タイマー設定セクション
                    VStack(alignment: .leading, spacing: 12) {
                        Text("タイマー設定")
                            .font(.headline)
                            .foregroundStyle(accentColor)
                            .padding(.leading, 8)
                        
                        NeumorphicInputCard {
                            VStack(spacing: 16) {
                                // 本数
                                Button {
                                    showingLapCountPicker = true
                                } label: {
                                    HStack {
                                        Text("本数")
                                            .foregroundStyle(accentColor.opacity(0.8))
                                        Spacer()
                                        Text("\(lapCount)本")
                                            .foregroundStyle(accentColor)
                                    }
                                }
                                
                                Divider()
                                    .background(accentColor.opacity(0.2))
                                
                                // サークル時間
                                Button {
                                    showingCircleTimePicker = true
                                } label: {
                                    HStack {
                                        Text("サークル時間")
                                            .foregroundStyle(accentColor.opacity(0.8))
                                        Spacer()
                                        Text("\(circleMinutes)分\(circleSeconds)秒")
                                            .foregroundStyle(accentColor)
                                        Text("(\(circleTimeInSeconds)秒)")
                                            .font(.caption)
                                            .foregroundStyle(accentColor.opacity(0.5))
                                    }
                                }
                                
                                Divider()
                                    .background(accentColor.opacity(0.2))
                                
                                // ウェーブ時間
                                Button {
                                    showingWavePicker = true
                                } label: {
                                    HStack {
                                        Text("ウェーブ時間")
                                            .foregroundStyle(accentColor.opacity(0.8))
                                        Spacer()
                                        Text("\(waveMinutes)分\(waveSeconds)秒")
                                            .foregroundStyle(accentColor)
                                        Text("(\(waveIntervalInSeconds)秒)")
                                            .font(.caption)
                                            .foregroundStyle(accentColor.opacity(0.5))
                                    }
                                }
                            }
                            .padding(20)
                        }
                    }
                    
                    // 人数設定セクション
                    VStack(alignment: .leading, spacing: 12) {
                        Text("人数設定")
                            .font(.headline)
                            .foregroundStyle(accentColor)
                            .padding(.leading, 8)
                        
                        NeumorphicInputCard {
                            VStack(spacing: 16) {
                                // 練習人数
                                Button {
                                    showingPeoplePicker = true
                                } label: {
                                    HStack {
                                        Text("練習人数")
                                            .foregroundStyle(accentColor.opacity(0.8))
                                        Spacer()
                                        Text("\(numberOfPeople)人")
                                            .foregroundStyle(accentColor)
                                    }
                                }
                                
                                Divider()
                                    .background(accentColor.opacity(0.2))
                                
                                // コース数
                                Button {
                                    showingCoursesPicker = true
                                } label: {
                                    HStack {
                                        Text("コース数")
                                            .foregroundStyle(accentColor.opacity(0.8))
                                        Spacer()
                                        Text("\(numberOfCourses)コース")
                                            .foregroundStyle(accentColor)
                                    }
                                }
                                
                                Divider()
                                    .background(accentColor.opacity(0.2))
                                
                                // 列数（自動計算・タップで詳細展開）
                                Button {
                                    withAnimation(.easeInOut(duration: 0.25)) {
                                        showingRowDetail.toggle()
                                    }
                                } label: {
                                    HStack {
                                        Text("列配置")
                                            .foregroundStyle(accentColor.opacity(0.8))
                                        Spacer()
                                        Text("\(numberOfRows)列")
                                            .font(.headline)
                                            .foregroundStyle(accentColor)
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(accentColor.opacity(0.4))
                                            .rotationEffect(.degrees(showingRowDetail ? 90 : 0))
                                    }
                                }
                                
                                // 展開時: 各列の人数を表示
                                if showingRowDetail {
                                    Divider()
                                        .background(accentColor.opacity(0.2))
                                    
                                    VStack(spacing: 8) {
                                        ForEach(Array(rowDistribution.enumerated()), id: \.offset) { index, people in
                                            HStack {
                                                Text("\(index + 1)列目")
                                                    .font(.system(size: 14, design: .rounded))
                                                    .foregroundStyle(accentColor.opacity(0.6))
                                                Spacer()
                                                Text("\(people)人")
                                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                                    .foregroundStyle(accentColor)
                                            }
                                            .padding(.horizontal, 4)
                                        }
                                    }
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                                }
                            }
                            .padding(20)
                        }
                        
                        Text("列数 = 練習人数 ÷ コース数（端数は均等分配）")
                            .font(.caption)
                            .foregroundStyle(accentColor.opacity(0.6))
                            .padding(.leading, 8)
                    }
                    
                    // タイマー開始ボタン
                    NavigationLink {
                        TimerView(viewModel: createViewModel())
                            .onAppear {
                                saveSettingsToHistory()
                            }
                    } label: {
                        NeumorphicPrimaryButton(text: "タイマーを開始", icon: "timer")
                    }
                    .disabled(!isValid)
                    .opacity(isValid ? 1 : 0.5)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 40)
            }
        }
        .navigationTitle("練習設定")
        .navigationBarTitleDisplayMode(.large)
        .toolbarColorScheme(.light, for: .navigationBar)
        .sheet(isPresented: $showingLapCountPicker) {
            NumberPickerSheet(
                title: "本数",
                value: $lapCount,
                range: 1...50,
                unit: "本",
                historyKey: "lapCount"
            )
        }
        .sheet(isPresented: $showingPeoplePicker) {
            NumberPickerSheet(
                title: "練習人数",
                value: $numberOfPeople,
                range: 1...100,
                unit: "人",
                historyKey: "numberOfPeople"
            )
        }
        .sheet(isPresented: $showingCoursesPicker) {
            NumberPickerSheet(
                title: "コース数",
                value: $numberOfCourses,
                range: 1...20,
                unit: "コース",
                historyKey: "numberOfCourses"
            )
        }
        .sheet(isPresented: $showingCircleTimePicker) {
            TimePickerSheet(
                title: "サークル時間",
                minutes: $circleMinutes,
                seconds: $circleSeconds,
                maxMinutes: 9,
                minutesKey: "circleMinutes",
                secondsKey: "circleSeconds"
            )
        }
        .sheet(isPresented: $showingWavePicker) {
            TimePickerSheet(
                title: "ウェーブ時間",
                minutes: $waveMinutes,
                seconds: $waveSeconds,
                maxMinutes: 5,
                minutesKey: "waveMinutes",
                secondsKey: "waveSeconds"
            )
        }
    }
    
    private func createViewModel() -> TimerViewModel {
        let settings = PracticeSettings(
            circleTime: circleTimeInSeconds,
            lapCount: lapCount,
            waveInterval: waveIntervalInSeconds,
            numberOfPeople: numberOfPeople,
            numberOfCourses: numberOfCourses
        )
        return TimerViewModel(settings: settings)
    }
    
    private func saveSettingsToHistory() {
        SettingsHistory.shared.saveCurrentSettings(
            lapCount: lapCount,
            numberOfPeople: numberOfPeople,
            numberOfCourses: numberOfCourses,
            circleMinutes: circleMinutes,
            circleSeconds: circleSeconds,
            waveMinutes: waveMinutes,
            waveSeconds: waveSeconds
        )
    }
}

/// 時間選択用のシート
struct TimePickerSheet: View {
    let title: String
    @Binding var minutes: Int
    @Binding var seconds: Int
    let maxMinutes: Int
    var minutesKey: String = ""
    var secondsKey: String = ""
    
    @Environment(\.dismiss) private var dismiss
    
    // ニューモフィズム配色
    private let backgroundColor = Color(hex: "E0E5EC")
    private let accentColor = Color(hex: "489CC1")
    
    private var history: [(minutes: Int, seconds: Int)] {
        guard !minutesKey.isEmpty else { return [] }
        return SettingsHistory.shared.getTimeHistory(minutesKey: minutesKey, secondsKey: secondsKey)
    }
    
    var totalSeconds: Int {
        minutes * 60 + seconds
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                backgroundColor
                    .ignoresSafeArea()
                
                VStack(spacing: 16) {
                    // 履歴ボタン
                    if !history.isEmpty {
                        VStack(spacing: 8) {
                            Text("最近使った値")
                                .font(.caption)
                                .foregroundStyle(accentColor.opacity(0.6))
                            HStack(spacing: 12) {
                                ForEach(Array(history.enumerated()), id: \.offset) { _, item in
                                    let total = item.minutes * 60 + item.seconds
                                    Button {
                                        minutes = item.minutes
                                        seconds = item.seconds
                                        dismiss()
                                    } label: {
                                        Text("\(total)秒")
                                            .font(.system(size: 14, weight: .medium, design: .rounded))
                                            .foregroundStyle(accentColor)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 8)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(backgroundColor)
                                                    .shadow(color: .white, radius: 4, x: -2, y: -2)
                                                    .shadow(color: Color(hex: "A3B1C6"), radius: 4, x: 2, y: 2)
                                            )
                                    }
                                }
                            }
                        }
                        .padding(.top, 16)
                    }
                    
                    // 合計表示
                    VStack(spacing: 8) {
                        Text("合計")
                            .font(.caption)
                            .foregroundStyle(accentColor.opacity(0.6))
                        Text("\(totalSeconds)秒")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundStyle(accentColor)
                    }
                    .padding(.top, history.isEmpty ? 20 : 4)
                    
                    // ピッカー
                    HStack(spacing: 40) {
                        // 分
                        VStack {
                            Text("分")
                                .font(.headline)
                                .foregroundStyle(accentColor.opacity(0.7))
                            Picker("分", selection: $minutes) {
                                ForEach(0...maxMinutes, id: \.self) { value in
                                    Text("\(value)").tag(value)
                                        .foregroundStyle(accentColor)
                                }
                            }
                            .pickerStyle(.wheel)
                            .frame(width: 100)
                        }
                        
                        // 秒
                        VStack {
                            Text("秒")
                                .font(.headline)
                                .foregroundStyle(accentColor.opacity(0.7))
                            Picker("秒", selection: $seconds) {
                                ForEach(0...59, id: \.self) { value in
                                    Text("\(value)").tag(value)
                                        .foregroundStyle(accentColor)
                                }
                            }
                            .pickerStyle(.wheel)
                            .frame(width: 100)
                        }
                    }
                    
                    Spacer()
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") {
                        dismiss()
                    }
                    .foregroundStyle(accentColor)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Neumorphic Components

/// ニューモフィズム入力カード
struct NeumorphicInputCard<Content: View>: View {
    let content: Content
    
    private let baseColor = Color(hex: "E0E5EC")
    private let lightShadow = Color.white
    private let darkShadow = Color(hex: "A3B1C6")
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(baseColor)
                    .shadow(color: lightShadow, radius: 8, x: -4, y: -4)
                    .shadow(color: darkShadow, radius: 8, x: 4, y: 4)
            )
    }
}

/// ニューモフィズムメインボタン
struct NeumorphicPrimaryButton: View {
    let text: String
    let icon: String
    
    private let baseColor = Color(hex: "E0E5EC")
    private let lightShadow = Color.white
    private let darkShadow = Color(hex: "A3B1C6")
    private let accentColor = Color(hex: "489CC1")
    
    var body: some View {
        HStack {
            Image(systemName: icon)
            Text(text)
        }
        .font(.headline)
        .foregroundStyle(accentColor)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(baseColor)
                .shadow(color: lightShadow, radius: 8, x: -4, y: -4)
                .shadow(color: darkShadow, radius: 8, x: 4, y: 4)
        )
    }
}

/// 数値選択用のシート
struct NumberPickerSheet: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let unit: String
    var historyKey: String = ""
    
    @Environment(\.dismiss) private var dismiss
    
    // ニューモフィズム配色
    private let backgroundColor = Color(hex: "E0E5EC")
    private let accentColor = Color(hex: "489CC1")
    
    private var history: [Int] {
        guard !historyKey.isEmpty else { return [] }
        return SettingsHistory.shared.getHistory(forKey: historyKey)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                backgroundColor
                    .ignoresSafeArea()
                
                VStack(spacing: 16) {
                    // 履歴ボタン
                    if !history.isEmpty {
                        VStack(spacing: 8) {
                            Text("最近使った値")
                                .font(.caption)
                                .foregroundStyle(accentColor.opacity(0.6))
                            HStack(spacing: 12) {
                                ForEach(history, id: \.self) { historyValue in
                                    Button {
                                        value = historyValue
                                        dismiss()
                                    } label: {
                                        Text("\(historyValue)\(unit)")
                                            .font(.system(size: 14, weight: .medium, design: .rounded))
                                            .foregroundStyle(accentColor)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 8)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(backgroundColor)
                                                    .shadow(color: .white, radius: 4, x: -2, y: -2)
                                                    .shadow(color: Color(hex: "A3B1C6"), radius: 4, x: 2, y: 2)
                                            )
                                    }
                                }
                            }
                        }
                        .padding(.top, 16)
                    }
                    
                    // 現在値表示
                    VStack(spacing: 8) {
                        Text("選択中")
                            .font(.caption)
                            .foregroundStyle(accentColor.opacity(0.6))
                        Text("\(value)\(unit)")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundStyle(accentColor)
                    }
                    .padding(.top, history.isEmpty ? 20 : 4)
                    
                    // ピッカー
                    Picker(title, selection: $value) {
                        ForEach(Array(range), id: \.self) { num in
                            Text("\(num)").tag(num)
                                .foregroundStyle(accentColor)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 200)
                    
                    Spacer()
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") {
                        dismiss()
                    }
                    .foregroundStyle(accentColor)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
