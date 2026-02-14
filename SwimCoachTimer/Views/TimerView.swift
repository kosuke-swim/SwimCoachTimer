import SwiftUI

/// メインタイマー画面 - Neumorphism Light Design
struct TimerView: View {
    @StateObject var viewModel: TimerViewModel
    @StateObject private var volumeButtonManager = VolumeButtonManager()
    @Environment(\.dismiss) private var dismiss
    
    // 履歴シート
    @State private var showingHistory = false
    
    // ニューモフィズム配色
    private let backgroundColor = Color(hex: "E0E5EC")
    private let accentColor = Color(hex: "489CC1")  // ライトブルー
    
    var body: some View {
        ZStack {
            // 背景（ライトグレー）
            backgroundColor
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 上部情報エリア
                topInfoBar
                    .padding(.top, 44)
                
                Spacer()
                
                // メインタイマーエリア
                ZStack {
                    // 円形プログレスバー
                    CircularProgressView(
                        progress: viewModel.elapsedTime / Double(viewModel.settings.circleTime),
                        totalTicks: viewModel.settings.circleTime
                    )
                    .frame(width: 320, height: 320)
                    
                    // タイマー表示
                    VStack(spacing: 12) {
                        // サークルと本数の情報（小さく横並び）
                        HStack(spacing: 20) {
                            // サークル情報
                            HStack(spacing: 4) {
                                Text("サークル")
                                    .font(.system(size: 11, weight: .regular))
                                    .foregroundStyle(accentColor.opacity(0.5))
                                Text("\(viewModel.settings.circleTime)秒")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(accentColor.opacity(0.7))
                            }
                            
                            // 本数情報
                            HStack(spacing: 4) {
                                Text("本数")
                                    .font(.system(size: 11, weight: .regular))
                                    .foregroundStyle(accentColor.opacity(0.5))
                                Text("\(viewModel.currentDisplayLap) / \(viewModel.settings.lapCount)")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(accentColor.opacity(0.7))
                            }
                        }
                        
                        Text(viewModel.formattedElapsedTime)
                            .font(.system(size: 56, weight: .semibold, design: .rounded))
                            .foregroundStyle(accentColor)
                            .monospacedDigit()
                        
                        // 残り時間
                        Text("残り \(viewModel.formattedRemainingTime)")
                            .font(.system(size: 14, weight: .regular, design: .rounded))
                            .foregroundStyle(accentColor.opacity(0.6))
                    }
                }
                
                Spacer()
                
                // 計測タイムリスト
                recordedTimesList
                    .frame(height: 200)
                    .padding(.bottom, 20)
            }
            
            // 気泡エフェクト
            BubbleEffectView(trigger: viewModel.bubbleTrigger)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbarColorScheme(.light, for: .navigationBar)
        .gesture(
            DragGesture()
                .onEnded { value in
                    // 停止中のみ、右方向スワイプで戻る
                    if !viewModel.isRunning && value.translation.width > 80 && abs(value.translation.height) < 100 {
                        dismiss()
                    }
                }
        )
        .overlay(alignment: .topLeading) {
            Button {
                dismiss()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                    Text("戻る")
                        .font(.system(size: 17))
                }
                .foregroundStyle(accentColor)
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .disabled(viewModel.isRunning)
            .opacity(viewModel.isRunning ? 0 : 1)
            .offset(x: viewModel.isRunning ? -100 : 0)
            .animation(.easeInOut(duration: 0.25), value: viewModel.isRunning)
        }
        .sheet(isPresented: $showingHistory) {
            TimeHistorySheet(records: viewModel.records, settings: viewModel.settings)
        }
        .onAppear {
            setupVolumeButton()
        }
        .onDisappear {
            volumeButtonManager.stopMonitoring()
        }
    }
    
    // MARK: - Top Info Bar
    
    private var topInfoBar: some View {
        let accentColor = Color(hex: "489CC1")
        return HStack {
            Spacer()
            
            // 履歴ボタン
            Button {
                showingHistory = true
            } label: {
                VStack(spacing: 2) {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.system(size: 20))
                    Text("履歴")
                        .font(.caption)
                }
                .foregroundStyle(accentColor.opacity(0.7))
            }
        }
        .padding(.horizontal, 24)
    }
    
    // MARK: - Recorded Times List
    
    private var recordedTimesList: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    ForEach(Array(viewModel.records.reversed().enumerated()), id: \.element.id) { index, record in
                        VStack(spacing: 0) {
                            // 点線ボーダー（最初以外）
                            if index > 0 {
                                Rectangle()
                                    .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                    .foregroundStyle(Color(hex: "489CC1").opacity(0.2))
                                    .frame(height: 1)
                                    .padding(.horizontal, 36)
                            }
                            
                            HStack {
                                // 本数-列-順位
                                let rank = getRank(for: record)
                                Text("\(record.lapNumber)-\(record.rowNumber)-\(rank)")
                                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                                    .foregroundStyle(Color(hex: "489CC1").opacity(0.5))
                                    .frame(width: 60, alignment: .leading)
                                
                                Spacer()
                                
                                // タイム
                                Text(formatTime(record.correctedTime))
                                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(Color(hex: "489CC1"))
                            }
                            .padding(.horizontal, 36)
                            .padding(.vertical, 12)
                        }
                        .id(record.id)
                        .transition(.asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .opacity
                        ))
                    }
                }
            }
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.85),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .onChange(of: viewModel.records.count) {
                // 新しい計測が追加されたら先頭にスクロール
                if let last = viewModel.records.last {
                    withAnimation(.spring(duration: 0.3)) {
                        proxy.scrollTo(last.id, anchor: .top)
                    }
                }
            }
        }
        .background(
            NeumorphicCard()
                .padding(.horizontal, 16)
        )
    }
    
    /// 同じ本・列内での順位を取得
    private func getRank(for record: LapRecord) -> Int {
        let sameGroupRecords = viewModel.records.filter {
            $0.lapNumber == record.lapNumber && $0.rowNumber == record.rowNumber
        }
        guard let index = sameGroupRecords.firstIndex(where: { $0.id == record.id }) else {
            return 1
        }
        return index + 1
    }
    
    // MARK: - Helper
    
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
    
    // MARK: - Volume Button Setup
    
    private func setupVolumeButton() {
        // タイマー動作中のみ長押し判定を使う（停止中は即時スタート）
        volumeButtonManager.shouldUseLongPress = { [weak viewModel] in
            viewModel?.isRunning ?? false
        }
        
        volumeButtonManager.onButtonPressed = { buttonType, pressedAt in
            let impact = UIImpactFeedbackGenerator(style: .medium)
            impact.impactOccurred()
            
            switch buttonType {
            case .volumeUp:
                if viewModel.isRunning {
                    viewModel.stop()
                } else {
                    viewModel.start(pressedAt: pressedAt)
                }
            case .volumeDown:
                if viewModel.isRunning {
                    if viewModel.pendingCount > 0 {
                        viewModel.recordTime()
                    }
                } else {
                    viewModel.reset()
                }
            }
        }
        
        volumeButtonManager.onButtonLongPressed = { buttonType in
            let impact = UIImpactFeedbackGenerator(style: .heavy)
            impact.impactOccurred()
            
            switch buttonType {
            case .volumeUp:
                // 計測中のみアンドゥ可能
                if viewModel.isRunning {
                    viewModel.undoLastRecord()
                }
            default:
                break
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            volumeButtonManager.startMonitoring()
        }
    }
}

// MARK: - Circular Progress View (Neumorphism Light Design)

struct CircularProgressView: View {
    let progress: Double
    let totalTicks: Int
    
    private let outerSize: CGFloat = 300
    private let trackWidth: CGFloat = 18
    
    // ライトニューモフィズム配色
    private let baseColor = Color(hex: "E0E5EC")
    private let lightShadow = Color.white
    private let darkShadow = Color(hex: "A3B1C6")
    private let accentColor = Color(hex: "489CC1")
    
    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let trackDiameter = outerSize - 30
            
            ZStack {
                // === 外側の円（浮き出し）===
                Circle()
                    .fill(baseColor)
                    .frame(width: outerSize, height: outerSize)
                    .shadow(color: lightShadow, radius: 12, x: -8, y: -8)
                    .shadow(color: darkShadow, radius: 12, x: 8, y: 8)
                    .position(center)
                
                // === トラック背景（窪み / インナーシャドウ）===
                Circle()
                    .stroke(
                        baseColor
                            .shadow(.inner(color: darkShadow.opacity(0.6), radius: 10, x: 4, y: 4))
                            .shadow(.inner(color: lightShadow.opacity(0.8), radius: 10, x: -4, y: -4)),
                        lineWidth: trackWidth
                    )
                    .frame(width: trackDiameter, height: trackDiameter)
                    .position(center)
                
                // === プログレスリング（進行部分）===
                if progress > 0 {
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            accentColor,
                            style: StrokeStyle(lineWidth: trackWidth - 2, lineCap: .round)
                        )
                        .frame(width: trackDiameter, height: trackDiameter)
                        .rotationEffect(.degrees(-90))
                        .position(center)
                }
            }
        }
    }
}

// MARK: - Neumorphic Card（浮き出しカード）

struct NeumorphicCard: View {
    private let baseColor = Color(hex: "E0E5EC")
    private let lightShadow = Color.white
    private let darkShadow = Color(hex: "A3B1C6")
    
    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(baseColor)
            .shadow(color: lightShadow, radius: 10, x: -6, y: -6)
            .shadow(color: darkShadow, radius: 10, x: 6, y: 6)
    }
}

/// 有機的なプレート形状（塗りつぶし用）
struct OrganicPlateShape: Shape {
    let blobPoints: [CGFloat]
    let baseSize: CGFloat
    let center: CGPoint
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        guard !blobPoints.isEmpty else {
            // フォールバック：単純な円
            path.addEllipse(in: CGRect(
                x: center.x - baseSize / 2,
                y: center.y - baseSize / 2,
                width: baseSize,
                height: baseSize
            ))
            return path
        }
        
        let segments = blobPoints.count
        let baseRadius = baseSize / 2
        let startAngle = -Double.pi / 2
        
        let firstRadius = baseRadius + blobPoints[0]
        let firstX = center.x + cos(startAngle) * firstRadius
        let firstY = center.y + sin(startAngle) * firstRadius
        path.move(to: CGPoint(x: firstX, y: firstY))
        
        for i in 1..<segments {
            let angle = startAngle + Double(i) / Double(segments) * 2 * .pi
            let radius = baseRadius + blobPoints[i]
            let x = center.x + cos(angle) * radius
            let y = center.y + sin(angle) * radius
            path.addLine(to: CGPoint(x: x, y: y))
        }
        
        path.closeSubpath()
        return path
    }
}

/// 有機的なリング形状
struct OrganicRingShape: Shape {
    let blobPoints: [CGFloat]
    let baseRadius: CGFloat
    let center: CGPoint
    let progress: Double
    var isClosed: Bool = false
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        guard !blobPoints.isEmpty else { return path }
        
        let segments = blobPoints.count
        let endIndex = isClosed ? segments : Int(Double(segments) * progress)
        
        guard endIndex > 0 else { return path }
        
        let startAngle = -Double.pi / 2
        let firstRadius = baseRadius + blobPoints[0]
        let firstX = center.x + cos(startAngle) * firstRadius
        let firstY = center.y + sin(startAngle) * firstRadius
        path.move(to: CGPoint(x: firstX, y: firstY))
        
        for i in 1..<endIndex {
            let angle = startAngle + Double(i) / Double(segments) * 2 * .pi
            let radius = baseRadius + blobPoints[i]
            let x = center.x + cos(angle) * radius
            let y = center.y + sin(angle) * radius
            path.addLine(to: CGPoint(x: x, y: y))
        }
        
        // 閉じたリングの場合は最初の点に戻る
        if isClosed {
            path.addLine(to: CGPoint(x: firstX, y: firstY))
        }
        
        return path
    }
}

/// ティックのランダムバリエーション（互換性のため残す）
struct TickVariation {
    var lengthMultiplier: CGFloat = 1.0
    var widthMultiplier: CGFloat = 1.0
    var angleOffset: Double = 0
    var curveOffset: Double = 0
    var curveAmount: CGFloat = 0
}

// MARK: - Time History Sheet

struct TimeHistorySheet: View {
    let records: [LapRecord]
    let settings: PracticeSettings
    @Environment(\.dismiss) private var dismiss
    
    // ニューモフィズム配色
    private let backgroundColor = Color(hex: "E0E5EC")
    private let accentColor = Color(hex: "489CC1")
    
    var recordsByLap: [Int: [LapRecord]] {
        Dictionary(grouping: records, by: { $0.lapNumber })
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                backgroundColor
                    .ignoresSafeArea()
                
                if records.isEmpty {
                    // 空状態
                    VStack(spacing: 16) {
                        Image(systemName: "stopwatch")
                            .font(.system(size: 60))
                            .foregroundStyle(accentColor.opacity(0.5))
                        Text("計測データなし")
                            .font(.headline)
                            .foregroundStyle(accentColor)
                        Text("タイム計測を開始してください")
                            .font(.subheadline)
                            .foregroundStyle(accentColor.opacity(0.6))
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            ForEach(recordsByLap.keys.sorted(), id: \.self) { lap in
                                VStack(alignment: .leading, spacing: 12) {
                                    // セクションヘッダー
                                    Text("\(lap)本目")
                                        .font(.headline)
                                        .foregroundStyle(accentColor)
                                        .padding(.leading, 8)
                                    
                                    // レコードカード
                                    NeumorphicInputCard {
                                        VStack(spacing: 12) {
                                            ForEach(Array((recordsByLap[lap] ?? []).enumerated()), id: \.element.id) { index, record in
                                                if index > 0 {
                                                    Divider()
                                                        .background(accentColor.opacity(0.2))
                                                }
                                                
                                                HStack {
                                                    Text("\(record.rowNumber)列")
                                                        .foregroundStyle(accentColor.opacity(0.6))
                                                    Spacer()
                                                    Text(formatTime(record.correctedTime))
                                                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                                                        .monospacedDigit()
                                                        .foregroundStyle(accentColor)
                                                }
                                            }
                                        }
                                        .padding(20)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 20)
                    }
                }
            }
            .navigationTitle("計測履歴")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") {
                        dismiss()
                    }
                    .foregroundStyle(accentColor)
                }
            }
        }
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

#Preview {
    NavigationStack {
        TimerView(viewModel: TimerViewModel(settings: PracticeSettings()))
    }
}

// MARK: - Color Extension for Hex

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
