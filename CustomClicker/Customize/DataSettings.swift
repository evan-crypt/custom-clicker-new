import SwiftUI
import UniformTypeIdentifiers

struct ExportBundle: Codable {
    var version: Int = 1
    var config: GameConfig
    var images: [String: Data] = [:]
    var sounds: [String: Data] = [:]
    var state: GameState? = nil
}

struct BundleDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct DataSettings: View {
    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme
    @State private var includeProgress = false
    @State private var exportDoc: BundleDocument?
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var status: String?
    @State private var confirm: ResetKind?

    enum ResetKind: String, Identifiable {
        case progress, look, everything
        var id: String { rawValue }
    }

    var body: some View {
        SettingsPage(title: "Presets & Data") {
            SettingsSection(title: "Theme Presets", icon: "swatchpalette", footer: "Presets change colors, clicker and currency. Your generators and progress stay.") {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(Preset.all) { p in
                        Button {
                            withAnimation(.easeInOut(duration: 0.4)) {
                                var c = store.config
                                p.apply(&c)
                                store.config = c
                            }
                            store.haptics.success(store.config.feedback)
                        } label: {
                            HStack(spacing: 10) {
                                Text(p.icon)
                                    .font(.system(size: 24))
                                    .frame(width: 44, height: 44)
                                    .background(
                                        Circle().fill(LinearGradient(colors: p.colors.map(\.color), startPoint: .topLeading, endPoint: .bottomTrailing))
                                    )
                                Text(p.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.primary)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.8)
                                Spacer(minLength: 0)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.liquid(shape: .rounded(18), padded: false))
                    }
                }
            }

            SettingsSection(title: "Share Your Setup", icon: "square.and.arrow.up", footer: "Exports one file with every setting, photo and sound so you can back it up or send it to a friend.") {
                ToggleRow(title: "Include progress", isOn: $includeProgress)
                HStack(spacing: 10) {
                    Button {
                        exportDoc = BundleDocument(data: makeExport())
                        showExporter = true
                    } label: {
                        Label("Export", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.liquidProminent)
                    Button {
                        showImporter = true
                    } label: {
                        Label("Import", systemImage: "square.and.arrow.down").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.liquid)
                }
                if let status {
                    Text(status).font(.caption).foregroundStyle(.secondary)
                }
            }

            SettingsSection(title: "Reset", icon: "arrow.counterclockwise") {
                Button {
                    confirm = .progress
                } label: {
                    Label("Reset Progress", systemImage: "gobackward").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquid)
                Button {
                    confirm = .look
                } label: {
                    Label("Reset All Customization", systemImage: "paintbrush").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquid)
                Button {
                    confirm = .everything
                } label: {
                    Label("Reset Everything", systemImage: "trash").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquid(tint: Color.red.opacity(0.5)))
            }
        }
        .fileExporter(isPresented: $showExporter, document: exportDoc, contentType: .json, defaultFilename: fileName) { result in
            switch result {
            case .success: status = "Exported."
            case .failure(let e): status = "Export failed: \(e.localizedDescription)"
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            importFile(url)
        }
        .confirmationDialog(confirmTitle, isPresented: Binding(get: { confirm != nil }, set: { if !$0 { confirm = nil } }), titleVisibility: .visible) {
            Button("Reset", role: .destructive) {
                guard let kind = confirm else { return }
                switch kind {
                case .progress: store.resetProgress()
                case .look: store.resetCustomization()
                case .everything:
                    store.resetCustomization()
                    store.resetProgress()
                }
                confirm = nil
            }
        } message: {
            Text("This can't be undone.")
        }
    }

    private var confirmTitle: String {
        switch confirm {
        case .progress: "Reset all progress?"
        case .look: "Reset every customization to default?"
        case .everything: "Reset everything?"
        case nil: ""
        }
    }

    private var fileName: String {
        let base = store.config.gameTitle.isEmpty ? "Clicker" : store.config.gameTitle
        return base.replacingOccurrences(of: "/", with: "-") + " Setup"
    }

    private func makeExport() -> Data {
        var bundle = ExportBundle(config: store.config)
        for name in store.config.referencedImages {
            if let d = ImageStore.data(name) { bundle.images[name] = d }
        }
        let f = store.config.feedback
        for name in [f.customClickSound, f.customPurchaseSound].compactMap({ $0 }) {
            if let d = try? Data(contentsOf: SoundEngine.folder.appendingPathComponent(name)) { bundle.sounds[name] = d }
        }
        if includeProgress { bundle.state = store.state }
        return (try? JSONEncoder().encode(bundle)) ?? Data()
    }

    private func importFile(_ url: URL) {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else {
            status = "Couldn't read that file."
            return
        }
        if let bundle = Persist.decode(data, defaults: ExportBundle(config: GameConfig())) {
            for (name, d) in bundle.images { ImageStore.write(d, name: name) }
            for (name, d) in bundle.sounds {
                try? d.write(to: SoundEngine.folder.appendingPathComponent(name), options: .atomic)
                store.sound.invalidate(name)
            }
            store.config = bundle.config
            if let s = bundle.state { store.state = s }
            store.saveConfig()
            store.saveState()
            status = "Imported \(bundle.config.gameTitle)."
        } else if let cfg = Persist.decode(data, defaults: GameConfig()) {
            store.config = cfg
            store.saveConfig()
            status = "Imported settings."
        } else {
            status = "That file isn't a clicker setup."
        }
    }
}
