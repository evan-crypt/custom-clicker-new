import SwiftUI
import UniformTypeIdentifiers

struct BonusSettings: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let b = store.config.bonus
        SettingsPage(title: "Bonus Spawns") {
            SettingsSection(title: "Bonus", icon: "star.circle") {
                ToggleRow(title: "Random bonus spawns", isOn: $store.config.bonus.enabled)
                Button {
                    store.spawnBonus()
                } label: {
                    Label("Spawn One Now", systemImage: "sparkles").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquidProminent)
                .disabled(!b.enabled)
            }
            SettingsSection(title: "Look", icon: "photo") {
                AssetEditor(asset: $store.config.bonus.asset, previewSize: 60)
                SliderRow(title: "Size", value: $store.config.bonus.size, range: 30...180, step: 1, format: { "\(Int($0))" })
                ToggleRow(title: "Glow", isOn: $store.config.bonus.glow)
                if b.glow {
                    ColorRow(title: "Glow color", color: $store.config.bonus.glowColor)
                }
            }
            SettingsSection(title: "Timing", icon: "timer") {
                SliderRow(title: "Min wait", value: $store.config.bonus.minInterval, range: 3...900, step: 1, format: { Fmt.duration($0) })
                SliderRow(title: "Max wait", value: $store.config.bonus.maxInterval, range: 3...1800, step: 1, format: { Fmt.duration($0) })
                SliderRow(title: "Stays on screen", value: $store.config.bonus.lifetime, range: 2...60, step: 1, format: { "\(Int($0))s" })
            }
            SettingsSection(title: "Reward", icon: "gift") {
                PickerRow(title: "Effect", selection: $store.config.bonus.effect, options: BonusEffect.allCases, label: { $0.label }, scrollable: true)
                if b.effect == .random || b.effect == .frenzy {
                    SliderRow(title: "Frenzy multiplier", value: $store.config.bonus.frenzyMultiplier, range: 1.5...100, step: 0.5, format: { "×\(Fmt.plain($0, 1))" })
                    SliderRow(title: "Frenzy duration", value: $store.config.bonus.frenzyDuration, range: 3...300, step: 1, format: { "\(Int($0))s" })
                }
                if b.effect == .random || b.effect == .lucky {
                    SliderRow(title: "Lucky reward", value: $store.config.bonus.luckySeconds, range: 10...7200, step: 10, format: { "\(Fmt.duration($0)) of production" })
                }
                if b.effect == .random || b.effect == .clickFrenzy {
                    SliderRow(title: "Click frenzy multiplier", value: $store.config.bonus.clickFrenzyMultiplier, range: 2...1000, step: 1, format: { "×\(Int($0))" })
                    SliderRow(title: "Click frenzy duration", value: $store.config.bonus.clickFrenzyDuration, range: 3...120, step: 1, format: { "\(Int($0))s" })
                }
            }
            SettingsSection(title: "Messages", icon: "text.bubble", footer: "{m} is the multiplier and {n} is the amount won.") {
                TextRow(title: "Frenzy", text: $store.config.bonus.frenzyText)
                TextRow(title: "Lucky", text: $store.config.bonus.luckyText)
                TextRow(title: "Click frenzy", text: $store.config.bonus.clickFrenzyText)
            }
        }
    }
}

struct GameplaySettings: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let g = store.config.gameplay
        SettingsPage(title: "Gameplay") {
            SettingsSection(title: "Clicking", icon: "hand.tap") {
                NumberRow(title: "Base click value", value: $store.config.gameplay.baseClick)
                SliderRow(title: "Click gives % of per second", value: $store.config.gameplay.clickCPSPercent, range: 0...100, step: 0.5, format: { "\(Fmt.plain($0, 1))%" })
                ToggleRow(title: "Auto clicker", subtitle: "Free clicks every second", isOn: $store.config.gameplay.autoClick)
                if g.autoClick {
                    SliderRow(title: "Auto clicks per second", value: $store.config.gameplay.autoClickRate, range: 0.1...50, step: 0.1, format: { Fmt.plain($0, 1) })
                }
            }
            SettingsSection(title: "Economy", icon: "chart.line.uptrend.xyaxis") {
                SliderRow(title: "Global multiplier", value: $store.config.gameplay.globalMultiplier, range: 0.1...100, step: 0.1, format: { "×\(Fmt.plain($0, 1))" })
                SliderRow(title: "Sell refund", value: $store.config.gameplay.sellRefund.percent(), range: 0...100, step: 1, format: { "\(Int($0))%" })
                NumberRow(title: "Starting amount", value: $store.config.gameplay.startingAmount, footnote: "Used after a reset or prestige")
            }
            SettingsSection(title: "Offline Earnings", icon: "moon.zzz") {
                ToggleRow(title: "Earn while away", isOn: $store.config.gameplay.offline)
                if g.offline {
                    SliderRow(title: "Rate", value: $store.config.gameplay.offlineRate.percent(), range: 1...100, step: 1, format: { "\(Int($0))%" })
                    SliderRow(title: "Max time", value: $store.config.gameplay.offlineMaxHours, range: 0.5...72, step: 0.5, format: { "\(Fmt.plain($0, 1))h" })
                }
            }
            SettingsSection(title: "Prestige", icon: "sparkles", footer: "Points = cube root of (all time earned ÷ requirement). Each point boosts production.") {
                ToggleRow(title: "Enable prestige", isOn: $store.config.gameplay.prestigeEnabled)
                if g.prestigeEnabled {
                    TextRow(title: "Action name", text: $store.config.gameplay.prestigeName)
                    TextRow(title: "Prestige currency", text: $store.config.gameplay.prestigeCurrency)
                    TextRow(title: "Prestige icon", text: $store.config.gameplay.prestigeIcon)
                    NumberRow(title: "Requirement", value: $store.config.gameplay.prestigeRequirement)
                    SliderRow(title: "Bonus per point", value: $store.config.gameplay.prestigeBonus, range: 0.1...25, step: 0.1, format: { "+\(Fmt.plain($0, 1))%" })
                }
            }
            SandboxSection(prestigeName: g.prestigeCurrency)
        }
    }
}

struct SandboxSection: View {
    @Environment(GameStore.self) private var store
    var prestigeName: String
    @State private var grant: Double = 1000

    var body: some View {
        SettingsSection(title: "Sandbox", icon: "wand.and.rays", footer: "Edit your progress directly. It's your game.") {
            NumberRow(title: "Bank", value: Binding(get: { store.state.currency.rounded(.down) }, set: { store.state.currency = $0 }))
            HStack(spacing: 10) {
                GlassNumberField(value: $grant)
                Button {
                    store.earn(grant)
                } label: {
                    Label("Add", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquidProminent)
            }
            NumberRow(title: prestigeName, value: Binding(get: { store.state.prestigePoints }, set: { store.state.prestigePoints = $0 }))
        }
    }
}

struct LayoutSettings: View {
    @Environment(GameStore.self) private var store
    @State private var newMessage = ""

    var body: some View {
        @Bindable var store = store
        let l = store.config.layout
        SettingsPage(title: "Layout & Bar") {
            SettingsSection(title: "Counter", icon: "number.square") {
                PickerRow(title: "Position", selection: $store.config.layout.counterPlacement, options: CounterPlacement.allCases, label: { $0.label })
                ToggleRow(title: "Glass panel", isOn: $store.config.layout.counterGlass)
                ToggleRow(title: "Show title", isOn: $store.config.layout.showTitle)
                ToggleRow(title: "Show currency name", isOn: $store.config.layout.showCurrencyName)
                ToggleRow(title: "Show currency icon", isOn: $store.config.layout.showIconInCounter)
                ToggleRow(title: "Show per second", isOn: $store.config.layout.showPerSecond)
                ToggleRow(title: "Show per click", isOn: $store.config.layout.showPerClick)
            }
            SettingsSection(title: "Bottom Bar", icon: "dock.rectangle") {
                ToggleRow(title: "Show labels", isOn: $store.config.layout.barLabels)
                TextRow(title: "Shop label", text: $store.config.layout.shopLabel)
                SymbolRow(title: "Shop icon", symbol: $store.config.layout.shopIcon)
                TextRow(title: "Upgrades label", text: $store.config.layout.upgradesLabel)
                SymbolRow(title: "Upgrades icon", symbol: $store.config.layout.upgradesIcon)
                TextRow(title: "Stats label", text: $store.config.layout.statsLabel)
                SymbolRow(title: "Stats icon", symbol: $store.config.layout.statsIcon)
                TextRow(title: "Customize label", text: $store.config.layout.customizeLabel)
                SymbolRow(title: "Customize icon", symbol: $store.config.layout.customizeIcon)
            }
            SettingsSection(title: "News Ticker", icon: "newspaper", footer: "Use {currency} to insert your currency name.") {
                ToggleRow(title: "Show ticker", isOn: $store.config.layout.ticker)
                if l.ticker {
                    SliderRow(title: "Speed", value: $store.config.layout.tickerSpeed, range: 5...200, step: 1, format: { "\(Int($0))" })
                    ForEach(l.tickerMessages.indices, id: \.self) { i in
                        HStack(spacing: 8) {
                            GlassTextField(placeholder: "Message", text: messageBinding(i), axis: .vertical)
                            GlassIconButton(systemName: "minus", size: 34, tint: Color.red.opacity(0.4)) {
                                if store.config.layout.tickerMessages.indices.contains(i) {
                                    store.config.layout.tickerMessages.remove(at: i)
                                }
                            }
                        }
                    }
                    HStack(spacing: 8) {
                        GlassTextField(placeholder: "New message", text: $newMessage)
                        GlassIconButton(systemName: "plus", size: 34) {
                            let m = newMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !m.isEmpty else { return }
                            store.config.layout.tickerMessages.append(m)
                            newMessage = ""
                        }
                    }
                }
            }
        }
    }

    private func messageBinding(_ i: Int) -> Binding<String> {
        Binding(
            get: { store.config.layout.tickerMessages.indices.contains(i) ? store.config.layout.tickerMessages[i] : "" },
            set: { if store.config.layout.tickerMessages.indices.contains(i) { store.config.layout.tickerMessages[i] = $0 } }
        )
    }
}

struct FeedbackSettings: View {
    @Environment(GameStore.self) private var store
    @State private var importing: SoundSlot?

    enum SoundSlot: Identifiable {
        case click, purchase
        var id: Int { self == .click ? 0 : 1 }
    }

    var body: some View {
        @Bindable var store = store
        let f = store.config.feedback
        SettingsPage(title: "Sound & Haptics") {
            SettingsSection(title: "Haptics", icon: "iphone.radiowaves.left.and.right") {
                ToggleRow(title: "Vibration", isOn: $store.config.feedback.haptics)
                if f.haptics {
                    PickerRow(title: "Click feel", selection: $store.config.feedback.clickHaptic, options: HapticStyle.allCases, label: { $0.label }, scrollable: true)
                    SliderRow(title: "Intensity", value: $store.config.feedback.hapticIntensity, range: 0.1...1, format: { "\(Int($0 * 100))%" })
                    ToggleRow(title: "Purchase vibration", isOn: $store.config.feedback.purchaseHaptic)
                }
            }
            SettingsSection(title: "Sound", icon: "speaker.wave.2") {
                ToggleRow(title: "Sound effects", subtitle: "System sounds follow the silent switch", isOn: $store.config.feedback.sound)
            }
            if f.sound {
                SettingsSection(title: "Click Sound", icon: "hand.tap") {
                    soundGrid(selected: $store.config.feedback.clickSoundID, custom: $store.config.feedback.useCustomClickSound)
                    customRow(name: f.customClickSound, use: $store.config.feedback.useCustomClickSound, slot: .click)
                }
                SettingsSection(title: "Purchase Sound", icon: "cart") {
                    soundGrid(selected: $store.config.feedback.purchaseSoundID, custom: $store.config.feedback.useCustomPurchaseSound)
                    customRow(name: f.customPurchaseSound, use: $store.config.feedback.useCustomPurchaseSound, slot: .purchase)
                }
                SettingsSection(title: "Custom Sound Volume", icon: "speaker.wave.3") {
                    SliderRow(title: "Volume", value: $store.config.feedback.volume, range: 0...1, format: { "\(Int($0 * 100))%" })
                }
            }
        }
        .fileImporter(isPresented: Binding(get: { importing != nil }, set: { if !$0 { importing = nil } }), allowedContentTypes: [.audio]) { result in
            guard let slot = importing else { return }
            importing = nil
            guard case .success(let url) = result, let name = SoundEngine.importSound(from: url) else { return }
            switch slot {
            case .click:
                store.config.feedback.customClickSound = name
                store.config.feedback.useCustomClickSound = true
            case .purchase:
                store.config.feedback.customPurchaseSound = name
                store.config.feedback.useCustomPurchaseSound = true
            }
        }
    }

    private func soundGrid(selected: Binding<Int>, custom: Binding<Bool>) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 8)], spacing: 8) {
            ForEach(SoundEngine.systemSounds) { s in
                let isOn = !custom.wrappedValue && selected.wrappedValue == s.id
                Button {
                    selected.wrappedValue = s.id
                    custom.wrappedValue = false
                    store.sound.preview(systemID: s.id)
                } label: {
                    Text(s.name)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.liquid(padded: false, prominent: isOn))
            }
        }
    }

    private func customRow(name: String?, use: Binding<Bool>, slot: SoundSlot) -> some View {
        HStack(spacing: 10) {
            Button {
                importing = slot
            } label: {
                Label(name == nil ? "Import Audio File" : "Replace File", systemImage: "waveform.badge.plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.liquid)
            if let name {
                Button {
                    use.wrappedValue = true
                    store.sound.playFile(name, volume: store.config.feedback.volume)
                } label: {
                    Label("Custom", systemImage: "play.fill")
                }
                .buttonStyle(.liquid(prominent: use.wrappedValue))
            }
        }
    }
}

struct PerformanceSettings: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        @Bindable var store = store
        SettingsPage(title: "Performance") {
            SettingsSection(title: "Frame Rate", icon: "speedometer", footer: "Lower numbers save battery and keep older iPhones smooth.") {
                SliderRow(title: "Background animation", value: $store.config.performance.backgroundFPS, range: 10...60, step: 5, format: { "\(Int($0)) fps" })
                SliderRow(title: "Tap effects", value: $store.config.performance.effectsFPS, range: 20...60, step: 5, format: { "\(Int($0)) fps" })
                SliderRow(title: "Max particles", value: $store.config.performance.maxParticles, range: 20...400, step: 10, format: { "\(Int($0))" })
                ToggleRow(title: "Ease off in Low Power Mode", subtitle: store.lowPower ? "Low Power Mode is on right now" : nil, isOn: $store.config.performance.autoLowPower)
            }
            SettingsSection(title: "Glass Detail", icon: "drop.halffull", footer: "Buttons, thumbs, knobs, cards and panels are always liquid glass. Full detail also turns slider tracks, toggle tracks and picker backgrounds into glass, which costs more to draw.") {
                ToggleRow(title: "Full glass detail", isOn: $store.config.theme.fullGlassDetail)
            }
            SettingsSection(title: "Quick Fixes", icon: "bolt.badge.checkmark") {
                Button {
                    store.config.performance = PerformanceConfig(backgroundFPS: 20, effectsFPS: 45, autoLowPower: true, maxParticles: 80)
                    store.config.background.rainCount = min(store.config.background.rainCount, 8)
                    store.config.theme.fullGlassDetail = false
                } label: {
                    Label("Battery Saver", systemImage: "leaf.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquid)
                Button {
                    store.config.performance = PerformanceConfig(backgroundFPS: 60, effectsFPS: 60, autoLowPower: true, maxParticles: 300)
                } label: {
                    Label("Max Smoothness", systemImage: "hare.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquid)
            }
        }
    }
}
