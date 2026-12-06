import SwiftUI

struct BackgroundView: View {
    let bg: BackgroundConfig
    let rainGlyph: String

    var body: some View {
        ZStack {
            base
            if bg.rain && bg.rainCount >= 1 {
                RainLayer(bg: bg, glyph: rainGlyph)
            }
            if bg.vignette {
                GeometryReader { geo in
                    RadialGradient(
                        colors: [.clear, .black.opacity(bg.vignetteStrength)],
                        center: .center,
                        startRadius: min(geo.size.width, geo.size.height) * 0.3,
                        endRadius: max(geo.size.width, geo.size.height) * 0.75
                    )
                }
                .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
    }

    @ViewBuilder private var base: some View {
        switch bg.style {
        case .solid:
            bg.color1.color
        case .gradient:
            if bg.radial {
                GeometryReader { geo in
                    RadialGradient(colors: [bg.color1.color, bg.color2.color], center: .center, startRadius: 0, endRadius: max(geo.size.width, geo.size.height) * 0.7)
                }
            } else {
                let rad = bg.gradientAngle * .pi / 180
                LinearGradient(
                    colors: [bg.color1.color, bg.color2.color],
                    startPoint: UnitPoint(x: 0.5 - cos(rad) / 2, y: 0.5 - sin(rad) / 2),
                    endPoint: UnitPoint(x: 0.5 + cos(rad) / 2, y: 0.5 + sin(rad) / 2)
                )
            }
        case .mesh:
            MeshLayer(bg: bg)
        case .image:
            GeometryReader { geo in
                ZStack {
                    bg.color2.color
                    if let ui = ImageStore.load(bg.imageFile) {
                        Image(uiImage: ui)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .blur(radius: bg.imageBlur)
                    }
                    Color.black.opacity(bg.imageDim)
                }
            }
        }
    }
}

struct MeshLayer: View {
    let bg: BackgroundConfig

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !bg.meshAnimated)) { tl in
            let t = Float(AppClock.elapsed(tl.date) * bg.meshSpeed)
            MeshGradient(width: 3, height: 3, points: Self.points(t), colors: colors)
        }
    }

    private var colors: [Color] {
        let a = bg.color1.color, b = bg.color2.color, c = bg.color3.color
        return [b, a, b, a, c, a, b, a, b]
    }

    static func points(_ t: Float) -> [SIMD2<Float>] {
        let s1: Float = sin(t) * 0.15
        let c1: Float = cos(t * 0.9) * 0.15
        let mx: Float = 0.5 + sin(t * 0.8) * 0.2
        let my: Float = 0.5 + cos(t * 0.6) * 0.2
        let tx: Float = 0.5 + sin(t * 0.5) * 0.1
        let bx: Float = 0.5 + cos(t * 0.7) * 0.1
        return [
            SIMD2<Float>(0, 0), SIMD2<Float>(tx, 0), SIMD2<Float>(1, 0),
            SIMD2<Float>(0, 0.5 + s1), SIMD2<Float>(mx, my), SIMD2<Float>(1, 0.5 + c1),
            SIMD2<Float>(0, 1), SIMD2<Float>(bx, 1), SIMD2<Float>(1, 1)
        ]
    }
}

struct RainLayer: View {
    let bg: BackgroundConfig
    let glyph: String

    var body: some View {
        TimelineView(.animation) { tl in
            let t = AppClock.elapsed(tl.date)
            Canvas { ctx, size in
                let s = bg.rainSize
                let text = ctx.resolve(Text(glyph).font(.system(size: s)))
                let n = Int(bg.rainCount)
                let span = size.height + s * 2
                for i in 0..<n {
                    let seed = Double(i) * 12.9898 + 1
                    let xr = fract(sin(seed) * 43758.5453)
                    let sv = 0.6 + 0.8 * fract(sin(seed * 1.7) * 24634.6345)
                    let off = fract(sin(seed * 3.1) * 1234.5678) * span
                    let y = (t * bg.rainSpeed * sv + off).truncatingRemainder(dividingBy: span) - s
                    let x = xr * size.width
                    var c = ctx
                    c.opacity = bg.rainOpacity
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .degrees(t * 40 * (xr - 0.5) + xr * 360))
                    c.draw(text, at: .zero, anchor: .center)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func fract(_ x: Double) -> Double { x - floor(x) }
}

struct RaysView: View {
    let bg: BackgroundConfig

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { tl in
            let t = AppClock.elapsed(tl.date)
            Canvas { ctx, size in
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let r = min(size.width, size.height) / 2
                let n = max(2, Int(bg.rayCount))
                let rot = t * bg.raySpeed * .pi / 180
                var path = Path()
                for i in 0..<n {
                    let a0 = rot + Double(i) * 2 * .pi / Double(n)
                    let a1 = a0 + .pi / Double(n)
                    path.move(to: c)
                    path.addArc(center: c, radius: r, startAngle: .radians(a0), endAngle: .radians(a1), clockwise: false)
                    path.closeSubpath()
                }
                let color = bg.rayColor.color
                ctx.fill(path, with: .radialGradient(Gradient(colors: [color, color.opacity(0)]), center: c, startRadius: 0, endRadius: r))
            }
        }
        .allowsHitTesting(false)
    }
}
