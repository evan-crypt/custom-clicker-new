import SwiftUI

struct ClickerSettings: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let c = store.config.clicker
        SettingsPage(title: "Clicker") {
            SettingsSection(title: "Appearance", icon: "photo") {
                AssetEditor(asset: $store.config.clicker.asset)
            }
            SettingsSection(title: "Size & Shape", icon: "square.on.circle") {
                SliderRow(title: "Size", value: $store.config.clicker.size, range: 60...400, step: 1, format: { "\(Int($0)) pt" })
                PickerRow(title: "Mask", selection: $store.config.clicker.shape, options: ClickerShape.allCases, label: { $0.label }, scrollable: true)
                if c.shape == .rounded {
                    SliderRow(title: "Corner radius", value: $store.config.clicker.cornerRadius, range: 0...200, step: 1, format: { "\(Int($0))" })
                }
                if c.asset.source == .image {
                    ToggleRow(title: "Fill shape", subtitle: "Off fits the whole photo inside", isOn: $store.config.clicker.imageFill)
                }
                SliderRow(title: "Rotation", value: $store.config.clicker.rotation, range: -180...180, step: 1, format: { "\(Int($0))°" })
                SliderRow(title: "Opacity", value: $store.config.clicker.opacity, range: 0.1...1, format: { "\(Int($0 * 100))%" })
                SliderRow(title: "Vertical position", value: $store.config.clicker.verticalOffset, range: -250...250, step: 1, format: { "\(Int($0))" })
            }
            SettingsSection(title: "Press", icon: "hand.tap") {
                SliderRow(title: "Squish", value: $store.config.clicker.pressScale, range: 0.6...1.2, format: { "\(Int($0 * 100))%" })
                SliderRow(title: "Bounciness", value: $store.config.clicker.bounce, range: 0...1, format: { "\(Int($0 * 100))%" })
                ToggleRow(title: "Tilt toward finger", isOn: $store.config.clicker.wobble)
            }
            SettingsSection(title: "Idle Motion", icon: "wind") {
                ToggleRow(title: "Breathing pulse", isOn: $store.config.clicker.pulse)
                if c.pulse {
                    SliderRow(title: "Pulse amount", value: $store.config.clicker.pulseAmount, range: 0...0.2, format: { "\(Fmt.plain($0 * 100, 1))%" })
                    SliderRow(title: "Pulse speed", value: $store.config.clicker.pulseSpeed, range: 0.1...4, format: { "\(Fmt.plain($0, 2))×" })
                }
                ToggleRow(title: "Spin", isOn: $store.config.clicker.spin)
                if c.spin {
                    SliderRow(title: "Spin speed", value: $store.config.clicker.spinSpeed, range: -360...360, step: 1, format: { "\(Int($0))°/s" })
                }
            }
            SettingsSection(title: "Glow & Shadow", icon: "light.max") {
                ToggleRow(title: "Glow", isOn: $store.config.clicker.glow)
                if c.glow {
                    ColorRow(title: "Glow color", color: $store.config.clicker.glowColor)
                    SliderRow(title: "Glow size", value: $store.config.clicker.glowRadius, range: 0...100, step: 1, format: { "\(Int($0))" })
                }
                ToggleRow(title: "Drop shadow", isOn: $store.config.clicker.shadow)
                if c.shadow {
                    SliderRow(title: "Shadow strength", value: $store.config.clicker.shadowOpacity, range: 0...1, format: { "\(Int($0 * 100))%" })
                    SliderRow(title: "Shadow blur", value: $store.config.clicker.shadowRadius, range: 0...60, step: 1, format: { "\(Int($0))" })
                }
            }
            SettingsSection(title: "Border", icon: "circle.dashed", footer: "Borders show when a mask shape is set.") {
                ToggleRow(title: "Border", isOn: $store.config.clicker.border)
                if c.border {
                    SliderRow(title: "Width", value: $store.config.clicker.borderWidth, range: 0.5...24, format: { Fmt.plain($0, 1) })
                    ColorRow(title: "Color", color: $store.config.clicker.borderColor)
                }
            }
            SettingsSection(title: "Glass Plate", icon: "circle.circle") {
                ToggleRow(title: "Liquid glass plate behind clicker", isOn: $store.config.clicker.glassPlate)
                if c.glassPlate {
                    SliderRow(title: "Plate padding", value: $store.config.clicker.glassPlatePadding, range: 0...100, step: 1, format: { "\(Int($0))" })
                }
            }
        }
    }
}

struct BackgroundSettings: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let bg = store.config.background
        SettingsPage(title: "Background") {
            SettingsSection(title: "Style", icon: "paintbrush") {
                GlassSegmented(selection: $store.config.background.style, options: BackgroundStyle.allCases, label: { $0.label })
                switch bg.style {
                case .solid:
                    ColorRow(title: "Color", color: $store.config.background.color1)
                case .gradient:
                    ColorRow(title: "Color 1", color: $store.config.background.color1)
                    ColorRow(title: "Color 2", color: $store.config.background.color2)
                    ToggleRow(title: "Radial", isOn: $store.config.background.radial)
                    if !bg.radial {
                        SliderRow(title: "Angle", value: $store.config.background.gradientAngle, range: 0...360, step: 1, format: { "\(Int($0))°" })
                    }
                case .mesh:
                    ColorRow(title: "Main", color: $store.config.background.color1)
                    ColorRow(title: "Corners", color: $store.config.background.color2)
                    ColorRow(title: "Center", color: $store.config.background.color3)
                    ToggleRow(title: "Animate", isOn: $store.config.background.meshAnimated)
                    if bg.meshAnimated {
                        SliderRow(title: "Speed", value: $store.config.background.meshSpeed, range: 0.05...3, format: { "\(Fmt.plain($0, 2))×" })
                    }
                case .image:
                    BackgroundPhotoPicker(file: $store.config.background.imageFile)
                    SliderRow(title: "Blur", value: $store.config.background.imageBlur, range: 0...40, step: 1, format: { "\(Int($0))" })
                    SliderRow(title: "Dim", value: $store.config.background.imageDim, range: 0...0.9, format: { "\(Int($0 * 100))%" })
                    ColorRow(title: "Fill color", color: $store.config.background.color2)
                }
            }
            SettingsSection(title: "Vignette", icon: "circle.lefthalf.filled") {
                ToggleRow(title: "Vignette", isOn: $store.config.background.vignette)
                if bg.vignette {
                    SliderRow(title: "Strength", value: $store.config.background.vignetteStrength, range: 0...1, format: { "\(Int($0 * 100))%" })
                }
            }
            SettingsSection(title: "Light Rays", icon: "sun.max") {
                ToggleRow(title: "Rays behind clicker", isOn: $store.config.background.rays)
                if bg.rays {
                    ColorRow(title: "Ray color", color: $store.config.background.rayColor)
                    SliderRow(title: "Count", value: $store.config.background.rayCount, range: 2...40, step: 1, format: { "\(Int($0))" })
                    SliderRow(title: "Speed", value: $store.config.background.raySpeed, range: -90...90, step: 1, format: { "\(Int($0))°/s" })
                    SliderRow(title: "Size", value: $store.config.background.raySize, range: 1...3, format: { "\(Fmt.plain($0, 2))×" })
                }
            }
            SettingsSection(title: "Falling Rain", icon: "cloud.rain") {
                ToggleRow(title: "Rain", isOn: $store.config.background.rain)
                if bg.rain {
                    ToggleRow(title: "Use currency icon", isOn: $store.config.background.rainUseCurrencyIcon)
                    if !bg.rainUseCurrencyIcon {
                        TextRow(title: "Rain emoji", text: $store.config.background.rainEmoji, placeholder: "🍪")
                    }
                    SliderRow(title: "Amount", value: $store.config.background.rainCount, range: 1...80, step: 1, format: { "\(Int($0))" })
                    SliderRow(title: "Speed", value: $store.config.background.rainSpeed, range: 5...400, step: 1, format: { "\(Int($0))" })
                    SliderRow(title: "Size", value: $store.config.background.rainSize, range: 8...80, step: 1, format: { "\(Int($0))" })
                    SliderRow(title: "Opacity", value: $store.config.background.rainOpacity, range: 0.05...1, format: { "\(Int($0 * 100))%" })
                }
            }
        }
    }
}

struct BackgroundPhotoPicker: View {
    @Binding var file: String?

    var body: some View {
        let binding = Binding<VisualAsset>(
            get: { VisualAsset(source: .image, imageFile: file) },
            set: { file = $0.imageFile }
        )
        AssetEditor(asset: binding, previewSize: 64, allowBackgroundRemoval: false, photoOnly: true)
    }
}

struct ThemeSettings: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let t = store.config.theme
        SettingsPage(title: "Theme & Glass") {
            SettingsSection(title: "Appearance", icon: "circle.lefthalf.filled") {
                GlassSegmented(selection: $store.config.theme.appearance, options: AppearanceMode.allCases, label: { $0.label })
                ColorRow(title: "Accent", color: $store.config.theme.accent, allowsAlpha: false)
                ColorRow(title: "Main text", color: $store.config.theme.textColor)
                ColorRow(title: "Secondary text", color: $store.config.theme.secondaryText)
            }
            SettingsSection(title: "Typography", icon: "textformat.size") {
                PickerRow(title: "Font", selection: $store.config.theme.fontDesign, options: FontDesignOption.allCases, label: { $0.label })
                PickerRow(title: "Weight", selection: $store.config.theme.fontWeight, options: FontWeightOption.allCases, label: { $0.label }, scrollable: true)
                SliderRow(title: "Counter size", value: $store.config.theme.counterSize, range: 20...90, step: 1, format: { "\(Int($0)) pt" })
            }
            SettingsSection(title: "Liquid Glass", icon: "drop.halffull", footer: "Applies to every button, slider, toggle and panel in the app.") {
                PickerRow(title: "Glass style", selection: $store.config.theme.glassVariant, options: GlassVariant.allCases, label: { $0.label })
                ToggleRow(title: "Interactive glass", subtitle: "Glass reacts and shimmers when touched", isOn: $store.config.theme.glassInteractive)
                ToggleRow(title: "Tint glass", isOn: $store.config.theme.glassTinted)
                if t.glassTinted {
                    ColorRow(title: "Tint color", color: $store.config.theme.glassTint, allowsAlpha: false)
                    SliderRow(title: "Tint strength", value: $store.config.theme.glassTintStrength, range: 0.05...1, format: { "\(Int($0 * 100))%" })
                }
                SliderRow(title: "Corner radius", value: $store.config.theme.cornerRadius, range: 6...40, step: 1, format: { "\(Int($0))" })
            }
            SettingsSection(title: "Preview", icon: "eye") {
                GlassPreview()
            }
        }
    }
}

struct GlassPreview: View {
    @State private var on = true
    @State private var value = 0.6
    @State private var seg = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Button("Glass") {}.buttonStyle(.liquid)
                Button("Prominent") {}.buttonStyle(.liquidProminent)
                GlassIconButton(systemName: "heart.fill") {}
            }
            GlassSlider(value: $value, range: 0...1)
            HStack {
                GlassSegmented(selection: $seg, options: [0, 1, 2], label: { ["One", "Two", "Three"][$0] })
                GlassToggle(isOn: $on)
            }
        }
    }
}

struct TextSettings: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        @Bindable var store = store
        SettingsPage(title: "Text & Currency") {
            SettingsSection(title: "Names", icon: "character.cursor.ibeam") {
                TextRow(title: "Game title", text: $store.config.gameTitle, placeholder: "Custom Clicker")
                TextRow(title: "Currency name", text: $store.config.currencyName, placeholder: "Cookies")
                TextRow(title: "Currency icon", text: $store.config.currencyIcon, placeholder: "🍪")
                TextRow(title: "Per second label", text: $store.config.perSecondLabel, placeholder: "per second")
                TextRow(title: "Per click label", text: $store.config.perClickLabel, placeholder: "per click")
            }
            SettingsSection(title: "Numbers", icon: "number") {
                PickerRow(title: "Format", selection: $store.config.numberStyle, options: NumberStyle.allCases, label: { $0.label }, scrollable: true)
                HStack {
                    Text("Decimals")
                    Spacer()
                    GlassStepper(value: $store.config.decimals.asDouble, step: 1, range: 0...4)
                }
                HStack {
                    Text("Example").foregroundStyle(.secondary)
                    Spacer()
                    Text(store.config.format(1_234_567_890)).font(.body.weight(.semibold).monospacedDigit())
                }
            }
            SettingsSection(title: "Floating Text", icon: "text.bubble", footer: "Use {n} for the amount, {icon} for the currency icon and {name} for the currency name.") {
                TextRow(title: "Template", text: $store.config.effects.floatingTemplate, placeholder: "+{n}")
                TextRow(title: "Critical prefix", text: $store.config.effects.critText, placeholder: "CRIT!")
            }
        }
    }
}

struct EffectsSettings: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let e = store.config.effects
        SettingsPage(title: "Effects") {
            SettingsSection(title: "Floating Numbers", icon: "textformat.123") {
                ToggleRow(title: "Show floating numbers", isOn: $store.config.effects.floatingText)
                if e.floatingText {
                    TextRow(title: "Template", text: $store.config.effects.floatingTemplate, placeholder: "+{n}")
                    ColorRow(title: "Color", color: $store.config.effects.floatingColor)
                    SliderRow(title: "Size", value: $store.config.effects.floatingSize, range: 10...72, step: 1, format: { "\(Int($0))" })
                    SliderRow(title: "Rise height", value: $store.config.effects.floatingRise, range: 0...400, step: 1, format: { "\(Int($0))" })
                    SliderRow(title: "Duration", value: $store.config.effects.floatingDuration, range: 0.2...4, format: { "\(Fmt.plain($0, 1))s" })
                }
            }
            SettingsSection(title: "Particles", icon: "sparkle") {
                ToggleRow(title: "Burst particles", isOn: $store.config.effects.particles)
                if e.particles {
                    ToggleRow(title: "Use clicker as particle", isOn: $store.config.effects.particleUseClicker)
                    if !e.particleUseClicker {
                        TextRow(title: "Particle emojis (mix several)", text: $store.config.effects.particleEmojis, placeholder: "🍪✨")
                    }
                    SliderRow(title: "Count per click", value: $store.config.effects.particleCount, range: 1...30, step: 1, format: { "\(Int($0))" })
                    SliderRow(title: "Size", value: $store.config.effects.particleSize, range: 6...80, step: 1, format: { "\(Int($0))" })
                    SliderRow(title: "Speed", value: $store.config.effects.particleSpeed, range: 20...900, step: 1, format: { "\(Int($0))" })
                    SliderRow(title: "Gravity", value: $store.config.effects.particleGravity, range: -800...3000, step: 10, format: { "\(Int($0))" })
                    SliderRow(title: "Lifetime", value: $store.config.effects.particleLifetime, range: 0.2...4, format: { "\(Fmt.plain($0, 1))s" })
                    ToggleRow(title: "Spin", isOn: $store.config.effects.particleSpin)
                }
            }
            SettingsSection(title: "Ripple", icon: "dot.radiowaves.left.and.right") {
                ToggleRow(title: "Tap ripple", isOn: $store.config.effects.ripple)
                if e.ripple {
                    ColorRow(title: "Ripple color", color: $store.config.effects.rippleColor)
                }
            }
            SettingsSection(title: "Critical Clicks", icon: "bolt.fill") {
                ToggleRow(title: "Critical clicks", isOn: $store.config.effects.crits)
                if e.crits {
                    SliderRow(title: "Chance", value: $store.config.effects.critChance.percent(), range: 0...100, step: 0.5, format: { "\(Fmt.plain($0, 1))%" })
                    SliderRow(title: "Multiplier", value: $store.config.effects.critMultiplier, range: 1.5...100, step: 0.5, format: { "×\(Fmt.plain($0, 1))" })
                    TextRow(title: "Text", text: $store.config.effects.critText, placeholder: "CRIT!")
                    ColorRow(title: "Color", color: $store.config.effects.critColor)
                    ToggleRow(title: "Screen shake", isOn: $store.config.effects.critShake)
                }
            }
        }
    }
}
