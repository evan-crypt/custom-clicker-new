import SwiftUI
import Observation

@Observable
final class EffectsEngine {
    struct Particle {
        var origin: CGPoint
        var vx: Double
        var vy: Double
        var gravity: Double
        var born: Double
        var life: Double
        var rotation: Double
        var spin: Double
        var size: Double
        var glyph: String
    }

    struct FloatText {
        var origin: CGPoint
        var born: Double
        var text: String
        var crit: Bool
        var drift: Double
    }

    struct Ripple {
        var origin: CGPoint
        var born: Double
    }

    static let imageGlyph = "\u{0}image"

    private(set) var burst = 0
    @ObservationIgnored private(set) var activeUntil: Double = 0
    @ObservationIgnored private(set) var particles: [Particle] = []
    @ObservationIgnored private(set) var texts: [FloatText] = []
    @ObservationIgnored private(set) var ripples: [Ripple] = []

    static func now() -> Double { Date().timeIntervalSinceReferenceDate }

    func spawnClick(at point: CGPoint, text: String, crit: Bool, config: GameConfig) {
        let now = Self.now()
        let e = config.effects
        prune(now: now, config: e)
        var end = now

        if e.ripple {
            ripples.append(Ripple(origin: point, born: now))
            if ripples.count > 20 { ripples.removeFirst(ripples.count - 20) }
            end = max(end, now + 0.55)
        }

        if e.floatingText {
            texts.append(FloatText(origin: point, born: now, text: text, crit: crit, drift: Double.random(in: -24...24)))
            if texts.count > 40 { texts.removeFirst(texts.count - 40) }
            end = max(end, now + e.floatingDuration)
        }

        let cap = max(10, Int(config.performance.maxParticles))
        if e.particles && e.particleCount >= 1 {
            let glyphs = particleGlyphs(config)
            let count = min(Int(e.particleCount) * (crit ? 2 : 1), cap)
            for _ in 0..<count {
                let angle = Double.random(in: (-.pi * 0.85)...(-.pi * 0.15))
                let speed = e.particleSpeed * Double.random(in: 0.55...1.15)
                particles.append(Particle(
                    origin: point,
                    vx: cos(angle) * speed,
                    vy: sin(angle) * speed,
                    gravity: e.particleGravity,
                    born: now,
                    life: e.particleLifetime * Double.random(in: 0.8...1.1),
                    rotation: Double.random(in: 0...(2 * .pi)),
                    spin: e.particleSpin ? Double.random(in: -6...6) : 0,
                    size: e.particleSize * Double.random(in: 0.75...1.2),
                    glyph: glyphs.randomElement() ?? "•"
                ))
            }
            if particles.count > cap { particles.removeFirst(particles.count - cap) }
            end = max(end, now + e.particleLifetime * 1.15)
        }

        if end > now {
            activeUntil = max(activeUntil, end + 0.05)
            burst &+= 1
        }
    }

    private func particleGlyphs(_ config: GameConfig) -> [String] {
        let e = config.effects
        if e.particleUseClicker {
            switch config.clicker.asset.source {
            case .emoji: return [config.clicker.asset.emoji]
            case .symbol, .image: return [Self.imageGlyph]
            }
        }
        let list = e.particleEmojis.map(String.init).filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return list.isEmpty ? ["•"] : list
    }

    private func prune(now: Double, config: EffectsConfig) {
        particles.removeAll { now - $0.born > $0.life }
        texts.removeAll { now - $0.born > max(config.floatingDuration, 0.1) }
        ripples.removeAll { now - $0.born > 0.6 }
    }

    func draw(_ ctx: inout GraphicsContext, now: Double, config: GameConfig, clickerImage: Image?) {
        let e = config.effects
        let theme = config.theme

        for r in ripples {
            let age = now - r.born
            guard age >= 0, age < 0.5 else { continue }
            let p = age / 0.5
            let radius = 18 + p * 80
            let rect = CGRect(x: r.origin.x - radius, y: r.origin.y - radius, width: radius * 2, height: radius * 2)
            ctx.stroke(Path(ellipseIn: rect), with: .color(e.rippleColor.color.opacity(1 - p)), lineWidth: 4 * (1 - p) + 0.5)
        }

        var resolved: [String: GraphicsContext.ResolvedText] = [:]
        var resolvedImage: GraphicsContext.ResolvedImage?
        if let clickerImage { resolvedImage = ctx.resolve(clickerImage) }

        for p in particles {
            let age = now - p.born
            guard age >= 0, age < p.life else { continue }
            let x = p.origin.x + p.vx * age
            let y = p.origin.y + p.vy * age + 0.5 * p.gravity * age * age
            let fade = min(1, (p.life - age) / max(p.life * 0.35, 0.01))
            var c = ctx
            c.opacity = fade
            c.translateBy(x: x, y: y)
            c.rotate(by: .radians(p.rotation + p.spin * age))
            if p.glyph == Self.imageGlyph {
                if let img = resolvedImage {
                    let s = p.size
                    c.draw(img, in: CGRect(x: -s / 2, y: -s / 2, width: s, height: s))
                }
            } else {
                let key = p.glyph
                let text: GraphicsContext.ResolvedText
                if let existing = resolved[key] {
                    text = existing
                } else {
                    text = ctx.resolve(Text(key).font(.system(size: e.particleSize)))
                    resolved[key] = text
                }
                let scale = p.size / max(e.particleSize, 1)
                c.scaleBy(x: scale, y: scale)
                c.draw(text, at: .zero, anchor: .center)
            }
        }

        let duration = max(e.floatingDuration, 0.1)
        for t in texts {
            let age = now - t.born
            guard age >= 0, age < duration else { continue }
            let p = age / duration
            let ease = 1 - pow(1 - p, 3)
            let pop = p < 0.12 ? 0.6 + (p / 0.12) * 0.5 : (p < 0.2 ? 1.1 - (p - 0.12) / 0.08 * 0.1 : 1)
            var c = ctx
            c.opacity = 1 - pow(p, 2.2)
            c.translateBy(x: t.origin.x + t.drift * ease, y: t.origin.y - 30 - e.floatingRise * ease)
            let s = (t.crit ? 1.35 : 1) * pop
            c.scaleBy(x: s, y: s)
            let color = t.crit ? e.critColor.color : e.floatingColor.color
            let font = Font.system(size: e.floatingSize, weight: theme.fontWeight.weight, design: theme.fontDesign.design)
            let shadow = c.resolve(Text(t.text).font(font).foregroundStyle(Color.black.opacity(0.35)))
            let text = c.resolve(Text(t.text).font(font).foregroundStyle(color))
            c.draw(shadow, at: CGPoint(x: 0, y: 2), anchor: .center)
            c.draw(text, at: .zero, anchor: .center)
        }
    }
}
