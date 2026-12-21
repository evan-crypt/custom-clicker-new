import SwiftUI

struct RootView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var sheet: SheetKind?
    @State private var detent: PresentationDetent = .medium

    var body: some View {
        let theme = store.config.theme
        GameScreen(sheet: $sheet, compact: sheet != nil && detent == .medium)
            .environment(\.theme, theme)
            .tint(theme.accent.color)
            .fontDesign(theme.fontDesign.design)
            .preferredColorScheme(theme.appearance.scheme)
            .sheet(item: $sheet) { kind in
                sheetContent(kind)
                    .environment(\.theme, theme)
                    .tint(theme.accent.color)
                    .fontDesign(theme.fontDesign.design)
                    .presentationDetents([.medium, .large], selection: $detent)
                    .presentationBackgroundInteraction(.enabled(upThrough: .medium))
                    .presentationDragIndicator(.visible)
            }
            .onChange(of: sheet) { _, _ in
                detent = .medium
            }
            .onChange(of: scenePhase) { _, phase in
                store.handleScene(phase)
            }
    }

    @ViewBuilder private func sheetContent(_ kind: SheetKind) -> some View {
        switch kind {
        case .shop: ShopView()
        case .upgrades: UpgradesView()
        case .stats: StatsView()
        case .customize: CustomizeHome()
        }
    }
}

struct GameScreen: View {
    @Environment(GameStore.self) private var store
    @Binding var sheet: SheetKind?
    var compact: Bool = false

    var body: some View {
        let cfg = store.config
        GeometryReader { geo in
            content(cfg, height: geo.size.height)
        }
        .coordinateSpace(.named("game"))
        .keyframeAnimator(initialValue: CGFloat(0), trigger: store.shakeTrigger) { content, x in
            content.offset(x: x)
        } keyframes: { _ in
            KeyframeTrack {
                SpringKeyframe(10, duration: 0.05)
                SpringKeyframe(-8, duration: 0.06)
                SpringKeyframe(5, duration: 0.06)
                SpringKeyframe(-2, duration: 0.06)
                SpringKeyframe(0, duration: 0.08)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.offlineReport)
    }

    private func content(_ cfg: GameConfig, height: CGFloat) -> some View {
        ZStack {
            BackgroundView(bg: cfg.background, rainGlyph: cfg.background.rainUseCurrencyIcon ? cfg.currencyIcon : cfg.background.rainEmoji, fps: store.backgroundFPS)

            VStack(spacing: 12) {
                if cfg.layout.counterPlacement == .top {
                    CounterView().padding(.top, 8)
                }
                BuffBar()
                Spacer(minLength: 0)
                if cfg.layout.counterPlacement == .center {
                    CounterView().padding(.bottom, 24)
                }
                ClickerView()
                    .offset(y: cfg.clicker.verticalOffset)
                    .scaleEffect(compact ? 0.72 : 1)
                    .offset(y: compact ? -height * 0.2 : 0)
                    .animation(.spring(response: 0.45, dampingFraction: 0.8), value: compact)
                Spacer(minLength: 0)
                if cfg.layout.ticker {
                    TickerView()
                }
                BottomBar(sheet: $sheet)
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.buffs)

            EffectsLayer()

            BonusLayer()

            VStack {
                ToastStack()
                Spacer()
            }
            .padding(.top, 4)

            if let amount = store.offlineReport {
                Color.black.opacity(0.25)
                    .ignoresSafeArea()
                    .onTapGesture { store.offlineReport = nil }
                OfflineCard(amount: amount)
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
            }
        }
    }
}
