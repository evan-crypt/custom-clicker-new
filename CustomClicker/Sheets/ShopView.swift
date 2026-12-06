import SwiftUI

struct ShopView: View {
    @Environment(GameStore.self) private var store
    @State private var amount: BuyAmount = .one
    @State private var selling = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    WalletHeader()
                    HStack(spacing: 10) {
                        GlassSegmented(selection: $selling, options: [false, true], label: { $0 ? "Sell" : "Buy" })
                            .frame(width: 140)
                        GlassSegmented(selection: $amount, options: BuyAmount.allCases, label: { $0.label })
                    }
                    let gens = store.config.generators
                    if gens.isEmpty {
                        ContentUnavailableView("No generators", systemImage: "building.2", description: Text("Add some in Customize → Generators."))
                            .liquidCard()
                    }
                    ForEach(Array(gens.enumerated()), id: \.element.id) { index, g in
                        if store.isGeneratorVisible(g, index: index) {
                            GeneratorRow(generator: g, amount: amount, selling: selling)
                        } else {
                            LockedRow()
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
            .navigationTitle(store.config.layout.shopLabel)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { CloseButton() }
            }
        }
    }
}

struct GeneratorRow: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme
    let generator: GeneratorDef
    let amount: BuyAmount
    let selling: Bool

    var body: some View {
        let cfg = store.config
        let owned = store.owned(generator)
        let count = selling ? store.sellCount(generator, amount) : store.buyCount(generator, amount)
        let price = selling ? store.sellValue(generator, count: count) : store.cost(of: generator, count: count)
        let enabled = selling ? count > 0 : store.state.currency >= price
        let each = store.output(of: generator)

        Button {
            if selling {
                store.sell(generator, count: count)
            } else {
                store.buy(generator, count: count)
            }
        } label: {
            HStack(spacing: 14) {
                AssetBadge(asset: generator.icon, size: 54)
                VStack(alignment: .leading, spacing: 3) {
                    Text(generator.name)
                        .font(.headline)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Text(cfg.currencyIcon)
                        Text(cfg.format(price))
                            .monospacedDigit()
                        if count > 1 {
                            Text("×\(count)").foregroundStyle(.secondary)
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(enabled ? (selling ? Color.green : theme.accent.color) : Color.secondary)
                    Text("+\(cfg.format(each)) \(cfg.perSecondLabel) each")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Text("\(owned)")
                    .font(.system(size: 28, weight: theme.fontWeight.weight))
                    .monospacedDigit()
                    .foregroundStyle(Color.primary.opacity(owned > 0 ? 0.9 : 0.25))
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.liquid(shape: .rounded(theme.cornerRadius), padded: false))
        .opacity(enabled ? 1 : 0.6)
    }
}

struct LockedRow: View {
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "lock.fill")
                .font(.title3)
                .frame(width: 54, height: 54)
                .liquidGlass(RoundedRectangle(cornerRadius: 16, style: .continuous))
            Text("???")
                .font(.headline)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(12)
        .liquidGlass(RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous))
        .opacity(0.6)
    }
}
