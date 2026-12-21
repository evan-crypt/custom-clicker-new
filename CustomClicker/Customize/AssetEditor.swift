import SwiftUI
import PhotosUI

struct AssetEditor: View {
    @Binding var asset: VisualAsset
    var previewSize: CGFloat = 72
    var allowBackgroundRemoval: Bool = true
    var photoOnly: Bool = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var working = false
    @State private var message: String?

    static let emojiSuggestions = ["🍪", "🍩", "🧁", "🍰", "🍕", "🍔", "🍎", "🍓", "🍌", "🥑", "💎", "💰", "🪙", "⭐️", "🌟", "🔥", "⚡️", "❤️", "🐱", "🐶", "🦊", "🐸", "🐙", "🦄", "🌳", "🍃", "🌸", "🪐", "🚀", "👾", "🎮", "🧠", "👑", "🎃", "❄️", "🫧"]
    static let symbolSuggestions = ["star.fill", "heart.fill", "bolt.fill", "flame.fill", "drop.fill", "leaf.fill", "sparkles", "moon.fill", "sun.max.fill", "cloud.fill", "snowflake", "diamond.fill", "circle.fill", "hexagon.fill", "seal.fill", "crown.fill", "gamecontroller.fill", "atom", "pawprint.fill", "fish.fill", "bird.fill", "tortoise.fill", "hare.fill", "globe.americas.fill", "music.note", "cup.and.saucer.fill", "birthday.cake.fill", "carrot.fill", "gift.fill", "trophy.fill"]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                AssetView(asset: asset, size: previewSize)
                    .clipShape(RoundedRectangle(cornerRadius: previewSize * 0.22, style: .continuous))
                    .frame(width: previewSize + 16, height: previewSize + 16)
                    .liquidGlass(RoundedRectangle(cornerRadius: previewSize * 0.3, style: .continuous))
                if !photoOnly {
                    GlassSegmented(selection: $asset.source, options: VisualSource.allCases, label: { $0.label })
                }
            }

            switch asset.source {
            case .emoji:
                GlassTextField(placeholder: "Type or paste any emoji or text", text: $asset.emoji)
                suggestionGrid(Self.emojiSuggestions) { e in
                    Text(e).font(.system(size: 26))
                } action: { e in
                    asset.emoji = e
                }
            case .symbol:
                GlassTextField(placeholder: "SF Symbol name", text: $asset.symbol)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                ColorRow(title: "Symbol color", color: $asset.symbolColor)
                suggestionGrid(Self.symbolSuggestions) { s in
                    Image(systemName: s).font(.system(size: 20, weight: .semibold))
                } action: { s in
                    asset.symbol = s
                }
            case .image:
                HStack(spacing: 10) {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label(asset.imageFile == nil ? "Choose Photo" : "Replace", systemImage: "photo.on.rectangle")
                    }
                    .buttonStyle(.liquidProminent)
                    if allowBackgroundRemoval && asset.imageFile != nil {
                        Button {
                            Task { await removeBackground() }
                        } label: {
                            Label("Cut Out", systemImage: "person.crop.rectangle")
                        }
                        .buttonStyle(.liquid)
                    }
                }
                .disabled(working)
                if working {
                    ProgressView().frame(maxWidth: .infinity)
                }
                if let message {
                    Text(message).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await load(item) }
        }
    }

    private func suggestionGrid<L: View>(_ items: [String], @ViewBuilder label: @escaping (String) -> L, action: @escaping (String) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            GlassEffectContainer(spacing: 6) {
                LazyHGrid(rows: [GridItem(.fixed(46), spacing: 8), GridItem(.fixed(46), spacing: 8)], spacing: 8) {
                    ForEach(items, id: \.self) { item in
                        Button {
                            action(item)
                        } label: {
                            label(item).frame(width: 46, height: 46)
                        }
                        .buttonStyle(.liquid(shape: .circle, padded: false))
                    }
                }
                .padding(4)
            }
        }
    }

    @MainActor
    private func load(_ item: PhotosPickerItem) async {
        working = true
        message = nil
        defer {
            working = false
            pickerItem = nil
        }
        guard let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) else {
            message = "Couldn't load that photo."
            return
        }
        guard let name = ImageStore.save(img) else {
            message = "Couldn't save that photo."
            return
        }
        asset.imageFile = name
        asset.source = .image
    }

    @MainActor
    private func removeBackground() async {
        guard let img = ImageStore.load(asset.imageFile) else { return }
        working = true
        message = nil
        defer { working = false }
        guard let cut = await ImageStore.removeBackground(img), let name = ImageStore.save(cut) else {
            message = "No subject found to cut out."
            return
        }
        asset.imageFile = name
    }
}
