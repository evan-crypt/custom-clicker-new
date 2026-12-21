import SwiftUI

struct EffectsLayer: View {
    @Environment(GameStore.self) private var store
    @State private var origin: CGPoint = .zero
    @State private var running = false

    var body: some View {
        let config = store.config
        let engine = store.effects
        let burst = engine.burst
        let clickerImage: Image? = config.effects.particleUseClicker ? AssetView.uiImage(for: config.clicker.asset).map { Image(uiImage: $0) } : nil
        TimelineView(.animation(minimumInterval: 1.0 / max(store.effectsFPS, 1), paused: !running)) { tl in
            let now = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, _ in
                ctx.translateBy(x: -origin.x, y: -origin.y)
                engine.draw(&ctx, now: now, config: config, clickerImage: clickerImage)
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
        .task(id: burst) {
            guard burst > 0 else { return }
            running = true
            let remaining = engine.activeUntil - EffectsEngine.now()
            if remaining > 0 {
                try? await Task.sleep(for: .seconds(remaining))
            }
            if !Task.isCancelled { running = false }
        }
        .onGeometryChange(for: CGPoint.self) { proxy in
            proxy.frame(in: .named("game")).origin
        } action: { newValue in
            origin = newValue
        }
    }
}

struct BonusLayer: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        GeometryReader { geo in
            if let spawn = store.bonus {
                BonusView(spawn: spawn, config: store.config.bonus) {
                    store.collectBonus()
                }
                .position(x: spawn.position.x * geo.size.width, y: spawn.position.y * geo.size.height)
                .id(spawn.id)
                .transition(.scale(scale: 0.2).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.6), value: store.bonus)
    }
}

struct BonusView: View {
    let spawn: BonusSpawn
    let config: BonusConfig
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            TimelineView(.animation) { tl in
                let t = AppClock.elapsed(tl.date)
                let age = tl.date.timeIntervalSince(spawn.spawnedAt)
                let remaining = config.lifetime - age
                let blink = remaining < 2.5 ? (0.55 + 0.45 * abs(sin(t * 10))) : 1
                AssetView(asset: config.asset, size: config.size)
                    .clipShape(RoundedRectangle(cornerRadius: config.size * 0.25, style: .continuous))
                    .rotationEffect(.degrees(sin(t * 2.2) * 12))
                    .scaleEffect(1 + 0.08 * sin(t * 4))
                    .opacity(blink)
                    .shadow(color: config.glow ? config.glowColor.color : .clear, radius: config.glow ? 20 : 0)
            }
            .frame(width: config.size, height: config.size)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Bonus")
    }
}
