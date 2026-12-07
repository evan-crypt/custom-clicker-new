import SwiftUI

struct StatsView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme
    @State private var confirmPrestige = false
    @State private var selected: AchievementDef?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    progress
                    achievements
                    if store.config.gameplay.prestigeEnabled {
                        prestige
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
            .navigationTitle(store.config.layout.statsLabel)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { CloseButton() }
            }
        }
    }

    private var progress: some View {
        let cfg = store.config
        let s = store.state
        return SettingsSection(title: "Progress", icon: "chart.line.uptrend.xyaxis") {
            stat("In bank", cfg.format(s.currency, whole: true))
            stat("Earned this run", cfg.format(s.totalEarned))
            stat("Earned all time", cfg.format(s.allTimeEarned))
            stat(cfg.perSecondLabel.capitalized, cfg.format(store.cps))
            stat("Highest per second", cfg.format(s.highestCPS))
            stat("Per click", cfg.format(store.clickValue))
            stat("Crit chance", "\(Fmt.plain(store.critChance * 100, 1))%")
            stat("Clicks", cfg.format(Double(s.clicks)))
            stat("Earned by clicking", cfg.format(s.handmade))
            stat("Generators owned", "\(store.totalOwned)")
            stat("Upgrades", "\(s.upgrades.count) / \(cfg.upgrades.count)")
            stat("Bonuses caught", "\(s.bonusesClicked)")
            stat("Production multiplier", "×\(Fmt.plain(store.permanentMultiplier, 2))")
            stat("Play time", Fmt.duration(s.playTime))
            stat("Started", s.startDate.formatted(date: .abbreviated, time: .omitted))
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.body.weight(.semibold).monospacedDigit())
        }
    }

    private var achievements: some View {
        let list = store.config.achievements
        let unlocked = list.filter { store.state.achievements.contains($0.id) }.count
        return SettingsSection(title: "Achievements · \(unlocked)/\(list.count)", icon: "trophy.fill") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 58), spacing: 10)], spacing: 10) {
                ForEach(list) { a in
                    let done = store.state.achievements.contains(a.id)
                    Button {
                        selected = a
                    } label: {
                        AssetView(asset: a.icon, size: 36)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .grayscale(done ? 0 : 1)
                            .opacity(done ? 1 : 0.35)
                            .frame(width: 58, height: 58)
                    }
                    .buttonStyle(.liquid(tint: done ? theme.accent.color.opacity(0.3) : nil, shape: .rounded(18), padded: false))
                }
            }
            if let a = selected {
                let done = store.state.achievements.contains(a.id)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(a.name).font(.headline)
                        Spacer()
                        Text(done ? "Unlocked" : "Locked")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(done ? theme.accent.color : .secondary)
                    }
                    if !a.description.isEmpty {
                        Text(a.description).font(.subheadline).foregroundStyle(.secondary)
                    }
                    if !done {
                        let p = min(1, store.progressValue(a) / max(a.threshold, 1))
                        ProgressBar(value: p)
                            .padding(.top, 4)
                    }
                    if a.rewardPercent > 0 {
                        Text("Reward: +\(Fmt.plain(a.rewardPercent, 1))% production")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .liquidGlass(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private var prestige: some View {
        let g = store.config.gameplay
        let gain = store.prestigeGain
        return SettingsSection(title: g.prestigeName, icon: "sparkles") {
            stat(g.prestigeCurrency, "\(g.prestigeIcon) \(store.config.format(store.state.prestigePoints))")
            stat("Bonus", "+\(Fmt.plain(store.state.prestigePoints * g.prestigeBonus, 1))%")
            stat("Gain on reset", "+\(store.config.format(gain))")
            stat("Times", "\(store.state.prestigeCount)")
            Button {
                confirmPrestige = true
            } label: {
                Label("\(g.prestigeName) now", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.liquidProminent)
            .disabled(gain <= 0)
            .confirmationDialog("Reset progress for \(store.config.format(gain)) \(g.prestigeCurrency)?", isPresented: $confirmPrestige, titleVisibility: .visible) {
                Button(g.prestigeName, role: .destructive) { store.prestige() }
            } message: {
                Text("Your bank, generators and upgrades reset. Achievements and \(g.prestigeCurrency) are kept.")
            }
        }
    }
}

struct ProgressBar: View {
    var value: Double
    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(theme.accent.color.gradient)
                    .frame(width: max(8, geo.size.width * value))
            }
        }
        .frame(height: 8)
        .modifier(DetailGlass(enabled: theme.fullGlassDetail))
    }
}
