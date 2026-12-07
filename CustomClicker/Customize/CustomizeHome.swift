import SwiftUI

enum CustomizePage: String, CaseIterable, Hashable {
    case clicker, background, theme, text, effects, bonus, generators, upgrades, achievements, gameplay, layout, feedback, performance, data

    var title: String {
        switch self {
        case .clicker: "Clicker"
        case .background: "Background"
        case .theme: "Theme & Glass"
        case .text: "Text & Currency"
        case .effects: "Effects"
        case .bonus: "Bonus Spawns"
        case .generators: "Generators"
        case .upgrades: "Upgrades"
        case .achievements: "Achievements"
        case .gameplay: "Gameplay"
        case .layout: "Layout & Bar"
        case .feedback: "Sound & Haptics"
        case .performance: "Performance"
        case .data: "Presets & Data"
        }
    }

    var icon: String {
        switch self {
        case .clicker: "hand.tap.fill"
        case .background: "photo.fill"
        case .theme: "paintpalette.fill"
        case .text: "textformat"
        case .effects: "sparkles"
        case .bonus: "star.circle.fill"
        case .generators: "building.2.fill"
        case .upgrades: "arrow.up.circle.fill"
        case .achievements: "trophy.fill"
        case .gameplay: "slider.horizontal.3"
        case .layout: "rectangle.3.group.fill"
        case .feedback: "speaker.wave.2.fill"
        case .performance: "speedometer"
        case .data: "square.and.arrow.up.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .clicker: "Image, size, motion"
        case .background: "Colors, photo, rays"
        case .theme: "Colors, fonts, glass"
        case .text: "Names and numbers"
        case .effects: "Particles, crits"
        case .bonus: "Timing and rewards"
        case .generators: "Add, edit, reorder"
        case .upgrades: "Costs and effects"
        case .achievements: "Goals and rewards"
        case .gameplay: "Economy, prestige"
        case .layout: "HUD, tabs, ticker"
        case .feedback: "Sounds, vibration"
        case .performance: "Smoothness, battery"
        case .data: "Themes, import, reset"
        }
    }
}

struct CustomizeHome: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Make it yours. Every change shows up live behind this sheet.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                    group("Look", [.clicker, .background, .theme, .text, .effects, .layout])
                    group("Game", [.generators, .upgrades, .achievements, .bonus, .gameplay])
                    group("More", [.feedback, .performance, .data])
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
            .navigationTitle(store.config.layout.customizeLabel)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { CloseButton() }
            }
            .navigationDestination(for: CustomizePage.self) { page in
                destination(page)
            }
            .navigationDestination(for: EditorRoute.self) { route in
                switch route {
                case .generator(let id): GeneratorEditor(id: id)
                case .upgrade(let id): UpgradeEditor(id: id)
                case .achievement(let id): AchievementEditor(id: id)
                }
            }
        }
    }

    private func group(_ title: String, _ pages: [CustomizePage]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.footnote.weight(.bold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
                .padding(.leading, 6)
            GlassEffectContainer(spacing: 12) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(pages, id: \.self) { page in
                        NavigationLink(value: page) {
                            VStack(alignment: .leading, spacing: 10) {
                                Image(systemName: page.icon)
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(theme.accent.color)
                                    .frame(width: 40, height: 40)
                                    .liquidGlass(Circle(), tint: theme.accent.color.opacity(0.15))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(page.title)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(Color.primary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                    Text(page.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                        }
                        .buttonStyle(.liquid(shape: .rounded(theme.cornerRadius), padded: false))
                    }
                }
            }
        }
    }

    @ViewBuilder private func destination(_ page: CustomizePage) -> some View {
        switch page {
        case .clicker: ClickerSettings()
        case .background: BackgroundSettings()
        case .theme: ThemeSettings()
        case .text: TextSettings()
        case .effects: EffectsSettings()
        case .bonus: BonusSettings()
        case .generators: GeneratorsList()
        case .upgrades: UpgradesList()
        case .achievements: AchievementsList()
        case .gameplay: GameplaySettings()
        case .layout: LayoutSettings()
        case .feedback: FeedbackSettings()
        case .performance: PerformanceSettings()
        case .data: DataSettings()
        }
    }
}

enum EditorRoute: Hashable {
    case generator(String)
    case upgrade(String)
    case achievement(String)
}
