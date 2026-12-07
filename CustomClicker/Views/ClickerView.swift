import SwiftUI
import UIKit

struct ClickerView: View {
    @Environment(GameStore.self) private var store
    @State private var pressed = false
    @State private var tilt: CGSize = .zero
    @State private var frameInGame: CGRect = .zero

    var body: some View {
        let c = store.config.clicker
        let size = CGFloat(c.size)
        ZStack {
            if store.config.background.rays {
                let bg = store.config.background
                RaysView(bg: bg)
                    .frame(width: size * c.raysScale(bg), height: size * c.raysScale(bg))
                    .modifier(SpinMotion(degreesPerSecond: bg.raySpeed))
                    .id("rays\(bg.raySpeed)")
            }
            ClickerVisual(config: c)
                .rotationEffect(.degrees(c.rotation))
                .modifier(SpinMotion(degreesPerSecond: c.spin ? c.spinSpeed : 0))
                .modifier(PulseMotion(amount: c.pulse ? c.pulseAmount : 0, speed: c.pulseSpeed))
                .id("motion\(c.spin)\(c.spinSpeed)\(c.pulse)\(c.pulseAmount)\(c.pulseSpeed)")
                .frame(width: size, height: size)
            .scaleEffect(pressed ? c.pressScale : 1)
            .rotation3DEffect(
                .degrees(pressed && c.wobble ? 14 : 0),
                axis: (x: -tilt.height, y: tilt.width, z: 0),
                perspective: 0.6
            )
            .animation(.spring(response: 0.22, dampingFraction: max(0.25, 1 - c.bounce * 0.7)), value: pressed)
            .opacity(c.opacity)
            .allowsHitTesting(false)

            TouchCatcher(circular: c.shape == .circle) { local in
                let center = CGPoint(x: size / 2, y: size / 2)
                tilt = CGSize(width: (local.x - center.x) / max(size / 2, 1), height: (local.y - center.y) / max(size / 2, 1))
                pressed = true
                let scale = frameInGame.width > 0 ? frameInGame.width / max(size, 1) : 1
                store.click(at: CGPoint(x: frameInGame.minX + local.x * scale, y: frameInGame.minY + local.y * scale))
            } onAllUp: {
                pressed = false
            }
            .frame(width: size, height: size)
        }
        .frame(width: size, height: size)
        .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .named("game"))
        } action: { newValue in
            frameInGame = newValue
        }
        .accessibilityElement()
        .accessibilityLabel("Clicker")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            store.click(at: CGPoint(x: frameInGame.midX, y: frameInGame.midY))
        }
    }
}

extension ClickerConfig {
    func raysScale(_ bg: BackgroundConfig) -> CGFloat { CGFloat(max(bg.raySize, 1)) * 2 }
}

struct SpinMotion: ViewModifier {
    var degreesPerSecond: Double
    @State private var on = false

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(on ? (degreesPerSecond >= 0 ? 360 : -360) : 0))
            .onAppear {
                guard abs(degreesPerSecond) > 0.01 else { return }
                withAnimation(.linear(duration: 360 / abs(degreesPerSecond)).repeatForever(autoreverses: false)) {
                    on = true
                }
            }
    }
}

struct PulseMotion: ViewModifier {
    var amount: Double
    var speed: Double
    @State private var on = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(amount > 0 ? (on ? 1 + amount : 1 - amount) : 1)
            .onAppear {
                guard amount > 0, speed > 0 else { return }
                withAnimation(.easeInOut(duration: 0.5 / speed).repeatForever(autoreverses: true)) {
                    on = true
                }
            }
    }
}

struct ClickerVisual: View {
    let config: ClickerConfig

    var body: some View {
        let size = CGFloat(config.size)
        let shape = config.shape.shape(corner: config.cornerRadius)
        let masked = config.shape != .none
        let pad = CGFloat((config.glow ? config.glowRadius * 2 : 0) + (config.shadow ? config.shadowRadius * 2.5 : 0) + 8)

        ZStack {
            if config.glassPlate {
                (masked ? shape : AnyShape(Circle()))
                    .fill(Color.clear)
                    .frame(width: size + config.glassPlatePadding * 2, height: size + config.glassPlatePadding * 2)
                    .liquidGlass(masked ? shape : AnyShape(Circle()))
            }
            AssetView(asset: config.asset, size: size, fill: config.imageFill)
                .clipShape(masked ? shape : AnyShape(Rectangle().inset(by: -size)))
                .overlay {
                    if config.border && masked {
                        shape.stroke(config.borderColor.color, lineWidth: config.borderWidth)
                    }
                }
                .shadow(color: config.glow ? config.glowColor.color : .clear, radius: config.glow ? config.glowRadius : 0)
                .shadow(color: config.shadow ? Color.black.opacity(config.shadowOpacity) : .clear, radius: config.shadowRadius, y: config.shadowRadius * 0.5)
                .padding(pad)
                .drawingGroup()
                .padding(-pad)
        }
    }
}

struct TouchCatcher: UIViewRepresentable {
    var circular: Bool
    var onDown: (CGPoint) -> Void
    var onAllUp: () -> Void

    func makeUIView(context: Context) -> TouchView {
        let v = TouchView()
        v.isMultipleTouchEnabled = true
        v.backgroundColor = .clear
        return v
    }

    func updateUIView(_ v: TouchView, context: Context) {
        v.circular = circular
        v.onDown = onDown
        v.onAllUp = onAllUp
    }

    final class TouchView: UIView {
        var circular = false
        var onDown: ((CGPoint) -> Void)?
        var onAllUp: (() -> Void)?

        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            guard circular else { return bounds.contains(point) }
            let c = CGPoint(x: bounds.midX, y: bounds.midY)
            let r = min(bounds.width, bounds.height) / 2
            return hypot(point.x - c.x, point.y - c.y) <= r
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            for t in touches { onDown?(t.location(in: self)) }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { checkUp(event) }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { checkUp(event) }

        private func checkUp(_ event: UIEvent?) {
            let active = event?.allTouches?.filter { $0.view === self && $0.phase != .ended && $0.phase != .cancelled } ?? []
            if active.isEmpty { onAllUp?() }
        }
    }
}
