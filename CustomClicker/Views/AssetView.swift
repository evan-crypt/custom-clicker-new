import SwiftUI

struct AssetView: View {
    var asset: VisualAsset
    var size: CGFloat
    var fill: Bool = true

    var body: some View {
        switch asset.source {
        case .emoji:
            Text(asset.emoji.isEmpty ? "❔" : asset.emoji)
                .font(.system(size: size * 0.82))
                .lineLimit(1)
                .minimumScaleFactor(0.05)
                .frame(width: size, height: size)
        case .symbol:
            Image(systemName: UIImage(systemName: asset.symbol) == nil ? "questionmark.square.dashed" : asset.symbol)
                .resizable()
                .scaledToFit()
                .foregroundStyle(asset.symbolColor.color)
                .frame(width: size * 0.9, height: size * 0.9)
                .frame(width: size, height: size)
        case .image:
            if let ui = ImageStore.load(asset.imageFile) {
                Image(uiImage: ui)
                    .resizable()
                    .aspectRatio(contentMode: fill ? .fill : .fit)
                    .frame(width: size, height: size)
                    .clipped()
            } else {
                Image(systemName: "photo")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.secondary)
                    .frame(width: size * 0.6, height: size * 0.6)
                    .frame(width: size, height: size)
            }
        }
    }

    static func uiImage(for asset: VisualAsset) -> UIImage? {
        switch asset.source {
        case .image:
            return ImageStore.load(asset.imageFile)
        case .symbol:
            let cfg = UIImage.SymbolConfiguration(pointSize: 64, weight: .bold)
            let color = UIColor(asset.symbolColor.color)
            return UIImage(systemName: asset.symbol, withConfiguration: cfg)?.withTintColor(color, renderingMode: .alwaysOriginal)
        case .emoji:
            return nil
        }
    }
}

struct AssetBadge: View {
    var asset: VisualAsset
    var size: CGFloat = 46

    var body: some View {
        AssetView(asset: asset, size: size * 0.78)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
            .frame(width: size, height: size)
            .liquidGlass(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
    }
}
