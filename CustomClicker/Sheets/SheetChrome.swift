import SwiftUI

struct CloseButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "xmark")
        }
    }
}

struct WalletHeader: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme

    var body: some View {
        let cfg = store.config
        HStack(spacing: 12) {
            Text(cfg.currencyIcon).font(.system(size: 30))
            VStack(alignment: .leading, spacing: 0) {
                Text(cfg.format(store.state.currency, whole: true))
                    .font(.title2.weight(theme.fontWeight.weight))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("\(cfg.format(store.cps)) \(cfg.perSecondLabel)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .liquidCard(padding: 14)
    }
}
