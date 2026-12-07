import SwiftUI
import QuartzCore

struct GlassSlider: View {
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 0
    var trackColors: [Color]? = nil
    @Environment(\.theme) private var theme
    @State private var dragging = false
    @State private var dragValue: Double?
    @State private var lastWrite: CFTimeInterval = 0

    private let thumbW: CGFloat = 38
    private let thumbH: CGFloat = 24

    var body: some View {
        GeometryReader { geo in
            let usable = max(geo.size.width - thumbW, 1)
            let span = max(range.upperBound - range.lowerBound, 0.000001)
            let shown = dragValue ?? value
            let frac = CGFloat(((shown - range.lowerBound) / span).clamped(0, 1))
            ZStack(alignment: .leading) {
                track
                if trackColors == nil {
                    Capsule()
                        .fill(theme.accent.color)
                        .frame(width: thumbW / 2 + usable * frac + 4, height: 8)
                }
                thumb
                    .offset(x: usable * frac)
            }
            .frame(height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        if !dragging {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.65)) { dragging = true }
                        }
                        let f = Double(((g.location.x - thumbW / 2) / usable).clamped(0, 1))
                        var v = range.lowerBound + f * span
                        if step > 0 { v = (v / step).rounded() * step }
                        v = v.clamped(range.lowerBound, range.upperBound)
                        guard v != dragValue else { return }
                        dragValue = v
                        let now = CACurrentMediaTime()
                        if now - lastWrite > 1.0 / 30.0 {
                            lastWrite = now
                            if v != value { value = v }
                        }
                    }
                    .onEnded { _ in
                        if let v = dragValue, v != value { value = v }
                        dragValue = nil
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { dragging = false }
                    }
            )
        }
        .frame(height: 34)
    }

    @ViewBuilder private var track: some View {
        if let trackColors {
            Capsule()
                .fill(LinearGradient(colors: trackColors, startPoint: .leading, endPoint: .trailing))
                .frame(height: 12)
                .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 0.5))
        } else if theme.fullGlassDetail {
            Capsule()
                .fill(Color.primary.opacity(0.06))
                .frame(height: 10)
                .liquidGlass(Capsule())
        } else {
            Capsule()
                .fill(Color.primary.opacity(0.12))
                .frame(height: 8)
        }
    }

    private var thumb: some View {
        Capsule()
            .fill(Color.white.opacity(dragging ? 0.05 : 0.95))
            .frame(width: thumbW, height: thumbH)
            .liquidGlass(Capsule(), interactive: true)
            .shadow(color: .black.opacity(dragging ? 0.08 : 0.22), radius: dragging ? 8 : 3, y: 1)
            .scaleEffect(dragging ? 1.45 : 1)
    }
}

struct GlassToggle: View {
    @Binding var isOn: Bool

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.68)) { isOn.toggle() }
        } label: {
            Color.clear.frame(width: 60, height: 32)
        }
        .buttonStyle(GlassToggleStyle(isOn: isOn))
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

private struct GlassToggleStyle: ButtonStyle {
    var isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        GlassToggleBody(isOn: isOn, pressing: configuration.isPressed)
    }
}

private struct GlassToggleBody: View {
    var isOn: Bool
    var pressing: Bool
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? theme.accent.color.opacity(0.9) : Color.primary.opacity(0.12))
                .frame(width: 60, height: 32)
                .modifier(DetailGlass(enabled: theme.fullGlassDetail, tint: isOn ? theme.accent.color.opacity(0.6) : nil))
            Capsule()
                .fill(Color.white.opacity(pressing ? 0.1 : 1))
                .frame(width: pressing ? 36 : 28, height: 28)
                .liquidGlass(Capsule(), interactive: true)
                .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                .padding(2)
                .scaleEffect(pressing ? 1.15 : 1)
        }
        .frame(width: 60, height: 32)
        .contentShape(Capsule())
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: pressing)
    }
}

struct GlassSegmented<T: Hashable>: View {
    @Binding var selection: T
    var options: [T]
    var label: (T) -> String
    var scrollable: Bool = false
    @Environment(\.theme) private var theme
    @Namespace private var ns

    var body: some View {
        if scrollable {
            ScrollView(.horizontal, showsIndicators: false) {
                row(expand: false).padding(4)
            }
            .modifier(DetailGlass(enabled: theme.fullGlassDetail, fallback: true))
        } else {
            row(expand: true)
                .padding(4)
                .modifier(DetailGlass(enabled: theme.fullGlassDetail, fallback: true))
        }
    }

    private func row(expand: Bool) -> some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.self) { opt in
                let selected = opt == selection
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { selection = opt }
                } label: {
                    Text(label(opt))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(selected ? Color.white : Color.primary)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: expand ? .infinity : nil)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(theme.accent.color.opacity(0.75))
                                    .liquidGlass(Capsule(), tint: theme.accent.color.opacity(0.6), interactive: true)
                                    .matchedGeometryEffect(id: "selection", in: ns)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct GlassStepper: View {
    @Binding var value: Double
    var step: Double = 1
    var range: ClosedRange<Double> = 0...1_000_000
    var format: (Double) -> String = { Fmt.plain($0) }

    var body: some View {
        HStack(spacing: 10) {
            GlassIconButton(systemName: "minus", size: 34) {
                value = max(range.lowerBound, value - step)
            }
            .disabled(value <= range.lowerBound)
            Text(format(value))
                .font(.body.weight(.semibold).monospacedDigit())
                .frame(minWidth: 40)
            GlassIconButton(systemName: "plus", size: 34) {
                value = min(range.upperBound, value + step)
            }
            .disabled(value >= range.upperBound)
        }
    }
}

struct GlassTextField: View {
    var placeholder: String
    @Binding var text: String
    var axis: Axis = .horizontal

    var body: some View {
        TextField(placeholder, text: $text, axis: axis)
            .textFieldStyle(.plain)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .liquidGlass(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct GlassNumberField: View {
    @Binding var value: Double
    var placeholder: String = "0"

    var body: some View {
        TextField(placeholder, value: $value, format: .number)
            .keyboardType(.decimalPad)
            .textFieldStyle(.plain)
            .multilineTextAlignment(.trailing)
            .font(.body.monospacedDigit())
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minWidth: 110, maxWidth: 170)
            .liquidGlass(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct GlassMenu<T: Hashable>: View {
    @Binding var selection: T
    var options: [T]
    var label: (T) -> String

    var body: some View {
        Menu {
            ForEach(options, id: \.self) { opt in
                Button {
                    selection = opt
                } label: {
                    if opt == selection {
                        Label(label(opt), systemImage: "checkmark")
                    } else {
                        Text(label(opt))
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(label(selection)).lineLimit(1)
                Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.bold))
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .liquidGlass(Capsule(), interactive: true)
        }
    }
}

struct DetailGlass: ViewModifier {
    var enabled: Bool
    var tint: Color? = nil
    var fallback: Bool = false

    func body(content: Content) -> some View {
        if enabled {
            content.liquidGlass(Capsule(), tint: tint)
        } else if fallback {
            content.background(Capsule().fill(Color.primary.opacity(0.07)))
        } else {
            content
        }
    }
}
