import SwiftUI

struct CounterView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme

    var body: some View {
        let cfg = store.config
        let l = cfg.layout
        VStack(spacing: 2) {
            if l.showTitle && !cfg.gameTitle.isEmpty {
                Text(cfg.gameTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.secondaryText.color)
            }
            HStack(spacing: 8) {
                if l.showIconInCounter && !cfg.currencyIcon.isEmpty {
                    Text(cfg.currencyIcon).font(.system(size: theme.counterSize * 0.75))
                }
                Text(cfg.format(store.state.currency, whole: true))
                    .font(.system(size: theme.counterSize, weight: theme.fontWeight.weight))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
            }
            .foregroundStyle(theme.textColor.color)
            if l.showCurrencyName && !cfg.currencyName.isEmpty {
                Text(cfg.currencyName)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(theme.textColor.color.opacity(0.9))
            }
            if l.showPerSecond || l.showPerClick {
                HStack(spacing: 12) {
                    if l.showPerSecond {
                        Text("\(cfg.format(store.cps)) \(cfg.perSecondLabel)")
                    }
                    if l.showPerClick {
                        Text("\(cfg.format(store.clickValue)) \(cfg.perClickLabel)")
                    }
                }
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(theme.secondaryText.color)
            }
        }
        .padding(.horizontal, l.counterGlass ? 26 : 0)
        .padding(.vertical, l.counterGlass ? 14 : 0)
        .modifier(OptionalGlass(enabled: l.counterGlass, radius: theme.cornerRadius + 8))
        .padding(.horizontal, 24)
    }
}

struct OptionalGlass: ViewModifier {
    var enabled: Bool
    var radius: Double

    func body(content: Content) -> some View {
        if enabled {
            content.liquidGlass(RoundedRectangle(cornerRadius: radius, style: .continuous))
        } else {
            content.shadow(color: .black.opacity(0.25), radius: 6, y: 2)
        }
    }
}

struct BuffBar: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme

    var body: some View {
        if !store.buffs.isEmpty {
            TimelineView(.periodic(from: .now, by: 0.25)) { tl in
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        ForEach(store.buffs) { b in
                            let remaining = max(0, b.endsAt.timeIntervalSince(tl.date))
                            HStack(spacing: 6) {
                                Image(systemName: b.kind == .clickFrenzy ? "hand.tap.fill" : "flame.fill")
                                Text("×\(Fmt.plain(b.multiplier, 1))")
                                Text("\(Int(ceil(remaining)))s").foregroundStyle(.secondary)
                            }
                            .font(.footnote.weight(.bold).monospacedDigit())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .liquidGlass(Capsule(), tint: theme.accent.color.opacity(0.35))
                        }
                    }
                }
            }
            .foregroundStyle(theme.textColor.color)
            .transition(.scale.combined(with: .opacity))
        }
    }
}

enum SheetKind: String, Identifiable, CaseIterable {
    case shop, upgrades, stats, customize
    var id: String { rawValue }
}

struct BottomBar: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme
    @Binding var sheet: SheetKind?

    var body: some View {
        let l = store.config.layout
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                item(.shop, l.shopLabel, l.shopIcon, badge: false)
                item(.upgrades, l.upgradesLabel, l.upgradesIcon, badge: true)
                item(.stats, l.statsLabel, l.statsIcon, badge: false)
                item(.customize, l.customizeLabel, l.customizeIcon, badge: false)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }

    private func item(_ kind: SheetKind, _ label: String, _ icon: String, badge: Bool) -> some View {
        Button {
            store.haptics.tap()
            sheet = kind
        } label: {
            VStack(spacing: 3) {
                Image(systemName: SymbolCache.name(icon, fallback: "questionmark"))
                    .font(.system(size: 20, weight: .semibold))
                    .frame(height: 24)
                if store.config.layout.barLabels {
                    Text(label)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .foregroundStyle(theme.textColor.color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, store.config.layout.barLabels ? 10 : 14)
            .overlay(alignment: .topTrailing) {
                if badge { UpgradeBadge() }
            }
        }
        .buttonStyle(.liquid(shape: .rounded(theme.cornerRadius), padded: false))
    }
}

struct UpgradeBadge: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme

    var body: some View {
        let count = store.affordableUpgradeCount
        if count > 0 {
            Text("\(count)")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(theme.accent.color))
                .padding(6)
        }
    }
}

struct ToastStack: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 8) {
            ForEach(store.toasts) { t in
                HStack(spacing: 12) {
                    AssetView(asset: t.icon, size: 32)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(t.title).font(.subheadline.weight(.bold))
                        if !t.message.isEmpty {
                            Text(t.message).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: 360)
                .liquidGlass(Capsule())
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.45, dampingFraction: 0.75), value: store.toasts)
    }
}

struct TickerView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme
    @State private var textWidth: CGFloat = 0

    var body: some View {
        let cfg = store.config
        let message = cfg.layout.tickerMessages
            .filter { !$0.isEmpty }
            .map { $0.replacingOccurrences(of: "{currency}", with: cfg.currencyName.lowercased()) }
            .joined(separator: "     •     ")
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { tl in
                let t = AppClock.elapsed(tl.date)
                let total = textWidth + geo.size.width
                let x = total > 0 ? geo.size.width - CGFloat((t * cfg.layout.tickerSpeed).truncatingRemainder(dividingBy: Double(total))) : 0
                Text(message)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(theme.textColor.color.opacity(0.85))
                    .fixedSize()
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { textWidth = $0 }
                    .offset(x: x)
                    .frame(maxHeight: .infinity)
            }
        }
        .frame(height: 34)
        .clipShape(Capsule())
        .liquidGlass(Capsule())
        .padding(.horizontal, 16)
    }
}

struct OfflineCard: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme
    var amount: Double

    var body: some View {
        VStack(spacing: 14) {
            Text("Welcome back!")
                .font(.title2.weight(.bold))
            Text("While you were away you earned")
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                Text(store.config.currencyIcon)
                Text(store.config.format(amount))
                    .monospacedDigit()
            }
            .font(.system(size: 34, weight: theme.fontWeight.weight))
            Text(store.config.currencyName)
                .font(.headline)
            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { store.offlineReport = nil }
            } label: {
                Text("Collect").frame(maxWidth: .infinity)
            }
            .buttonStyle(.liquidProminent)
        }
        .padding(24)
        .frame(maxWidth: 340)
        .liquidGlass(RoundedRectangle(cornerRadius: 34, style: .continuous))
        .padding(30)
    }
}
