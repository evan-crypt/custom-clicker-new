import SwiftUI

extension EnvironmentValues {
    @Entry var theme = ThemeConfig()
}

extension ThemeConfig {
    func glass(tint: Color? = nil, interactive: Bool) -> Glass {
        var g: Glass = glassVariant == .clear ? .clear : .regular
        if let tint {
            g = g.tint(tint)
        } else if glassTinted {
            g = g.tint(glassTint.color.opacity(glassTintStrength))
        }
        if interactive { g = g.interactive() }
        return g
    }
}

struct LiquidGlassModifier<S: Shape>: ViewModifier {
    @Environment(\.theme) private var theme
    var shape: S
    var tint: Color?
    var interactive: Bool?

    func body(content: Content) -> some View {
        content.glassEffect(theme.glass(tint: tint, interactive: interactive ?? false), in: shape)
    }
}

extension View {
    func liquidGlass<S: Shape>(_ shape: S, tint: Color? = nil, interactive: Bool? = nil) -> some View {
        modifier(LiquidGlassModifier(shape: shape, tint: tint, interactive: interactive))
    }

    func liquidCard(padding: CGFloat = 16) -> some View {
        modifier(LiquidCardModifier(padding: padding))
    }
}

struct LiquidCardModifier: ViewModifier {
    @Environment(\.theme) private var theme
    var padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .liquidGlass(RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous))
    }
}

enum LiquidShape {
    case capsule, circle, rounded(Double)

    var shape: AnyShape {
        switch self {
        case .capsule: AnyShape(Capsule())
        case .circle: AnyShape(Circle())
        case .rounded(let r): AnyShape(RoundedRectangle(cornerRadius: r, style: .continuous))
        }
    }
}

struct LiquidButtonStyle: ButtonStyle {
    var prominent: Bool = false
    var tint: Color? = nil
    var shape: LiquidShape = .capsule
    var padded: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        LiquidButtonBody(configuration: configuration, prominent: prominent, tint: tint, shape: shape, padded: padded)
    }
}

private struct LiquidButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let prominent: Bool
    let tint: Color?
    let shape: LiquidShape
    let padded: Bool
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let fill: Color? = tint ?? (prominent ? theme.accent.color.opacity(0.85) : nil)
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(prominent ? Color.white : Color.primary)
            .padding(.horizontal, padded ? 18 : 0)
            .padding(.vertical, padded ? 11 : 0)
            .contentShape(shape.shape)
            .liquidGlass(shape.shape, tint: fill, interactive: theme.glassInteractive)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.spring(response: 0.28, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == LiquidButtonStyle {
    static var liquid: LiquidButtonStyle { LiquidButtonStyle() }
    static var liquidProminent: LiquidButtonStyle { LiquidButtonStyle(prominent: true) }
    static func liquid(tint: Color? = nil, shape: LiquidShape = .capsule, padded: Bool = true, prominent: Bool = false) -> LiquidButtonStyle {
        LiquidButtonStyle(prominent: prominent, tint: tint, shape: shape, padded: padded)
    }
}

struct GlassIconButton: View {
    var systemName: String
    var size: CGFloat = 40
    var tint: Color? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.4, weight: .bold))
                .frame(width: size, height: size)
        }
        .buttonStyle(.liquid(tint: tint, shape: .circle, padded: false))
    }
}
