import SwiftUI

/// 気泡エフェクトを表示するView
struct BubbleEffectView: View {
    /// 気泡を発生させるトリガー（値が変わるたびに気泡が発生）
    let trigger: Int
    
    /// 現在表示中の気泡
    @State private var bubbles: [Bubble] = []
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(bubbles) { bubble in
                    Circle()
                        .fill(.white.opacity(bubble.opacity))
                        .frame(width: bubble.size, height: bubble.size)
                        .position(x: bubble.x, y: bubble.y)
                        .blur(radius: 0.5)
                }
            }
            .onChange(of: trigger) { _, _ in
                spawnBubbles(in: geometry.size)
            }
        }
        .allowsHitTesting(false) // タッチを通過させる
    }
    
    /// 気泡を生成してアニメーション
    private func spawnBubbles(in size: CGSize) {
        let bubbleCount = Int.random(in: 3...5)
        
        for i in 0..<bubbleCount {
            // 少しずつ遅延させて自然な感じに
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.08) {
                let bubble = Bubble(
                    size: CGFloat.random(in: 8...18),
                    x: CGFloat.random(in: size.width * 0.2...size.width * 0.8),
                    y: size.height, // 画面下から開始
                    opacity: Double.random(in: 0.4...0.7)
                )
                
                bubbles.append(bubble)
                
                // アニメーションで上に浮かばせる
                withAnimation(.easeOut(duration: Double.random(in: 1.2...2.0))) {
                    if let index = bubbles.firstIndex(where: { $0.id == bubble.id }) {
                        bubbles[index].y = -50 // 画面外に
                        bubbles[index].opacity = 0
                    }
                }
                
                // アニメーション終了後に削除
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                    bubbles.removeAll { $0.id == bubble.id }
                }
            }
        }
    }
}

/// 気泡のモデル
struct Bubble: Identifiable {
    let id = UUID()
    var size: CGFloat
    var x: CGFloat
    var y: CGFloat
    var opacity: Double
}

#Preview {
    ZStack {
        LinearGradient(
            colors: [Color(red: 0.2, green: 0.7, blue: 1.0), Color(red: 0.1, green: 0.4, blue: 0.9)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        
        BubbleEffectView(trigger: 1)
    }
}
