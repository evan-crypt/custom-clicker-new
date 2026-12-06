import SwiftUI

struct UpgradesView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    WalletHeader()
                    let available = store.availableUpgrades
                    if available.isEmpty {
                        ContentUnavailableView("Nothing yet", systemImage: "sparkles", description: Text("Buy more generators to unlock upgrades."))
                            .liquidCard()
                    }
                    ForEach(available) { u in
                        UpgradeRow(upgrade: u)
                    }
                    let bought = store.config.upgrades.filter { store.state.upgrades.contains($0.id) }
                    if !bought.isEmpty {
                        Text("Owned · \(bought.count)")
                            .font(.footnote.weight(.bold))
                            .textCase(.uppercase)
                            .foregroundStyle(.secondary)
                            .padding(.top, 10)
                            .padding(.leading, 6)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 10)], spacing: 10) {
                            ForEach(bought) { u in
                                AssetBadge(asset: u.icon, size: 52)
                                    .accessibilityLabel(u.name)
                            }
                        }
                        .liquidCard(padding: 12)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
            .navigationTitle(store.config.layout.upgradesLabel)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { CloseButton() }
            }
        }
    }
}

struct UpgradeRow: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme
    let upgrade: UpgradeDef

    var body: some View {
        let cfg = store.config
        let affordable = store.state.currency >= upgrade.cost
        Button {
            store.buy(upgrade)
        } label: {
            HStack(spacing: 14) {
                AssetBadge(asset: upgrade.icon, size: 50)
                VStack(alignment: .leading, spacing: 3) {
                    Text(upgrade.name).font(.headline).lineLimit(1)
                    if !upgrade.description.isEmpty {
                        Text(upgrade.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(cfg.currencyIcon)
                    Text(cfg.format(upgrade.cost))
                        .monospacedDigit()
                }
                .font(.subheadline.weight(.bold))
                .foregroundStyle(affordable ? theme.accent.color : Color.secondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.liquid(shape: .rounded(theme.cornerRadius), padded: false))
        .opacity(affordable ? 1 : 0.6)
    }
}
