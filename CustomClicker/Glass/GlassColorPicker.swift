import SwiftUI

struct ColorSwatch: View {
    var color: RGBA
    var size: CGFloat = 34

    var body: some View {
        ZStack {
            Checkerboard().clipShape(Circle())
            Circle().fill(color.color)
        }
        .frame(width: size, height: size)
        .overlay(Circle().strokeBorder(.white.opacity(0.6), lineWidth: 1.5))
        .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
    }
}

struct Checkerboard: View {
    private static let tile: UIImage = {
        let s: CGFloat = 6
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        return UIGraphicsImageRenderer(size: CGSize(width: s * 2, height: s * 2), format: format).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: s * 2, height: s * 2))
            UIColor(white: 0.78, alpha: 1).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            ctx.fill(CGRect(x: s, y: s, width: s, height: s))
        }
    }()

    var body: some View {
        Image(uiImage: Self.tile)
            .resizable(resizingMode: .tile)
    }
}

struct ColorRow: View {
    var title: String
    @Binding var color: RGBA
    var allowsAlpha: Bool = true
    @State private var showing = false

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Button {
                showing = true
            } label: {
                HStack(spacing: 8) {
                    Text(color.hex).font(.caption.monospaced()).foregroundStyle(.secondary)
                    ColorSwatch(color: color, size: 28)
                }
                .padding(.leading, 12)
                .padding(.trailing, 4)
                .padding(.vertical, 4)
            }
            .buttonStyle(.liquid(padded: false))
        }
        .sheet(isPresented: $showing) {
            GlassColorPicker(title: title, color: $color, allowsAlpha: allowsAlpha)
                .presentationDetents([.medium, .large])
                .presentationBackgroundInteraction(.enabled(upThrough: .medium))
        }
    }
}

struct GlassColorPicker: View {
    var title: String
    @Binding var color: RGBA
    var allowsAlpha: Bool = true
    @Environment(\.dismiss) private var dismiss
    @State private var h: Double = 0
    @State private var s: Double = 0
    @State private var b: Double = 0
    @State private var a: Double = 1
    @State private var hex: String = ""
    @State private var loaded = false

    static let palette: [RGBA] = [
        RGBA(1, 1, 1), RGBA(0.85, 0.85, 0.87), RGBA(0.55, 0.55, 0.58), RGBA(0.25, 0.25, 0.27), RGBA(0.05, 0.05, 0.06),
        RGBA(1, 0.23, 0.19), RGBA(1, 0.45, 0.2), RGBA(1, 0.68, 0.28), RGBA(1, 0.84, 0.04), RGBA(0.98, 0.93, 0.6),
        RGBA(0.2, 0.78, 0.35), RGBA(0.55, 0.9, 0.4), RGBA(0.19, 0.69, 0.78), RGBA(0.35, 0.78, 0.98), RGBA(0, 0.48, 1),
        RGBA(0.35, 0.34, 0.84), RGBA(0.69, 0.32, 0.87), RGBA(1, 0.18, 0.57), RGBA(1, 0.6, 0.78), RGBA(0.6, 0.4, 0.25),
        RGBA(0.42, 0.24, 0.13), RGBA(0.13, 0.07, 0.05), RGBA(0.02, 0.2, 0.4), RGBA(0.1, 0.3, 0.15), RGBA(0.25, 0.05, 0.4)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    HStack(spacing: 16) {
                        ColorSwatch(color: color, size: 64)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Hex").font(.caption).foregroundStyle(.secondary)
                            GlassTextField(placeholder: "#FFAA33", text: $hex)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .onSubmit { applyHex() }
                        }
                    }
                    .liquidCard()

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10) {
                        ForEach(Self.palette, id: \.self) { c in
                            Button {
                                setFrom(c.withAlpha(a))
                            } label: {
                                ColorSwatch(color: c, size: 40)
                                    .padding(6)
                            }
                            .buttonStyle(.liquid(shape: .circle, padded: false))
                        }
                    }
                    .liquidCard()

                    VStack(alignment: .leading, spacing: 14) {
                        labeled("Hue") {
                            GlassSlider(value: $h, range: 0...1, trackColors: stride(from: 0.0, through: 1.0, by: 0.1).map { Color(hue: $0, saturation: 1, brightness: 1) })
                        }
                        labeled("Saturation") {
                            GlassSlider(value: $s, range: 0...1, trackColors: [Color(hue: h, saturation: 0, brightness: b), Color(hue: h, saturation: 1, brightness: b)])
                        }
                        labeled("Brightness") {
                            GlassSlider(value: $b, range: 0...1, trackColors: [.black, Color(hue: h, saturation: s, brightness: 1)])
                        }
                        if allowsAlpha {
                            labeled("Opacity") {
                                GlassSlider(value: $a, range: 0...1, trackColors: [Color(hue: h, saturation: s, brightness: b).opacity(0), Color(hue: h, saturation: s, brightness: b)])
                            }
                        }
                    }
                    .liquidCard()
                }
                .padding()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            let c = color.hsbComponents
            h = c.h
            s = c.s
            b = c.b
            a = color.a
            hex = color.hex
        }
        .onChange(of: h) { push() }
        .onChange(of: s) { push() }
        .onChange(of: b) { push() }
        .onChange(of: a) { push() }
    }

    private func labeled<C: View>(_ t: String, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(t).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            c()
        }
    }

    private func push() {
        guard loaded else { return }
        let new = RGBA.hsb(h, s, b, a)
        if new != color { color = new }
        hex = new.hex
    }

    private func setFrom(_ c: RGBA) {
        let comps = c.hsbComponents
        h = comps.h
        s = comps.s
        b = comps.b
        a = c.a
        color = c
        hex = c.hex
    }

    private func applyHex() {
        setFrom(RGBA(hex: hex).withAlpha(a))
    }
}
