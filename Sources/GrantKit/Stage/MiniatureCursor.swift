import SwiftUI

/// Animated vector pointer with subtle press ripple used across all miniature UI stages.
struct MiniatureCursor: View {
    let position: CGPoint
    var isClicking: Bool = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.accentColor.opacity(isClicking ? 0.65 : 0.0), lineWidth: 2)
                .frame(width: 28, height: 28)
                .scaleEffect(isClicking ? 1.15 : 0.5)

            Image(systemName: "cursorarrow")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.55), radius: 2, x: 0, y: 1)
                .overlay(
                    Image(systemName: "cursorarrow")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(.black)
                )
                .scaleEffect(isClicking ? 0.86 : 1.0)
                .offset(x: 4, y: 6)
        }
        .frame(width: 34, height: 34)
        .position(position)
        .animation(.spring(response: 0.42, dampingFraction: 0.8), value: position)
        .animation(.easeOut(duration: 0.18), value: isClicking)
        .allowsHitTesting(false)
    }
}

/// Pure opacity pulse outline so GPU compositing never triggers layout invalidation in `NSHostingView`.
struct TargetPulseRing: View {
    var color: Color = .accentColor
    var cornerRadius: CGFloat = 7
    @State private var pulse = false

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .stroke(color, lineWidth: 2)
            .opacity(pulse ? 0.95 : 0.25)
            .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: pulse)
            .onAppear {
                pulse = true
            }
            .allowsHitTesting(false)
    }
}
