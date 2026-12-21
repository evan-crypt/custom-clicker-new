import SwiftUI

extension GameStore {
    func generatorBinding(_ id: String) -> Binding<GeneratorDef> {
        Binding(
            get: { self.config.generators.first { $0.id == id } ?? GeneratorDef(id: id) },
            set: { new in
                if let i = self.config.generators.firstIndex(where: { $0.id == id }) { self.config.generators[i] = new }
            }
        )
    }

    func upgradeBinding(_ id: String) -> Binding<UpgradeDef> {
        Binding(
            get: { self.config.upgrades.first { $0.id == id } ?? UpgradeDef(id: id) },
            set: { new in
                if let i = self.config.upgrades.firstIndex(where: { $0.id == id }) { self.config.upgrades[i] = new }
            }
        )
    }

    func achievementBinding(_ id: String) -> Binding<AchievementDef> {
        Binding(
            get: { self.config.achievements.first { $0.id == id } ?? AchievementDef(id: id) },
            set: { new in
                if let i = self.config.achievements.firstIndex(where: { $0.id == id }) { self.config.achievements[i] = new }
            }
        )
    }

    func ownedBinding(_ id: String) -> Binding<Double> {
        Binding(
            get: { Double(self.state.owned[id] ?? 0) },
            set: { self.state.owned[id] = max(0, Int($0.rounded())) }
        )
    }
}

extension Array {
    mutating func moveElement(at index: Int, by offset: Int) {
        let target = index + offset
        guard indices.contains(index), indices.contains(target) else { return }
        swapAt(index, target)
    }
}

struct LiveBadge: View {
    enum Kind {
        case owned(String), upgrade(String), achievement(String)
    }

    @Environment(GameStore.self) private var store
    @Environment(\.theme) private var theme
    var kind: Kind

    var body: some View {
        let text: String? = {
            switch kind {
            case .owned(let id):
                let n = store.state.owned[id] ?? 0
                return n > 0 ? "\(n)" : nil
            case .upgrade(let id):
                return store.state.upgrades.contains(id) ? "Owned" : nil
            case .achievement(let id):
                return store.state.achievements.contains(id) ? "Done" : nil
            }
        }()
        if let text {
            Text(text)
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(theme.accent.color.opacity(0.3)))
        }
    }
}

struct EditorListRow: View {
    @Environment(\.theme) private var theme
    var icon: VisualAsset
    var title: String
    var subtitle: String
    var badge: LiveBadge.Kind? = nil
    var canMoveUp: Bool
    var canMoveDown: Bool
    var onMove: (Int) -> Void
    var route: EditorRoute

    var body: some View {
        HStack(spacing: 10) {
            NavigationLink(value: route) {
                HStack(spacing: 12) {
                    AssetBadge(asset: icon, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(title).font(.headline).lineLimit(1)
                            if let badge {
                                LiveBadge(kind: badge)
                            }
                        }
                        .foregroundStyle(Color.primary)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.tertiary)
                }
                .padding(10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.liquid(shape: .rounded(theme.cornerRadius), padded: false))
            VStack(spacing: 6) {
                GlassIconButton(systemName: "chevron.up", size: 30) { onMove(-1) }
                    .disabled(!canMoveUp)
                GlassIconButton(systemName: "chevron.down", size: 30) { onMove(1) }
                    .disabled(!canMoveDown)
            }
        }
    }
}

// MARK: Generators

struct GeneratorsList: View {
    @Environment(GameStore.self) private var store
    @State private var confirmReset = false

    var body: some View {
        let gens = store.config.generators
        let cfg = store.config
        SettingsPage(title: "Generators") {
            HStack(spacing: 10) {
                Button {
                    withAnimation { store.config.generators.append(GeneratorDef(name: "Generator \(gens.count + 1)")) }
                } label: {
                    Label("Add", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquidProminent)
                Button {
                    confirmReset = true
                } label: {
                    Label("Defaults", systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquid)
            }
            ForEach(Array(gens.enumerated()), id: \.element.id) { index, g in
                EditorListRow(
                    icon: g.icon,
                    title: g.name,
                    subtitle: "\(cfg.currencyIcon) \(cfg.format(g.baseCost)) · +\(cfg.format(g.baseOutput))/s · ×\(Fmt.plain(g.costGrowth, 2))",
                    badge: .owned(g.id),
                    canMoveUp: index > 0,
                    canMoveDown: index < gens.count - 1,
                    onMove: { off in withAnimation { store.config.generators.moveElement(at: index, by: off) } },
                    route: .generator(g.id)
                )
            }
        }
        .confirmationDialog("Restore the default generators?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Restore Defaults", role: .destructive) { store.config.generators = Defaults.generators }
        }
    }
}

struct GeneratorEditor: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var confirmDelete = false

    var body: some View {
        let g = store.generatorBinding(id)
        SettingsPage(title: g.wrappedValue.name) {
            SettingsSection(title: "Icon", icon: "photo") {
                AssetEditor(asset: g.icon, previewSize: 60)
            }
            SettingsSection(title: "Info", icon: "info.circle") {
                TextRow(title: "Name", text: g.name)
                TextRow(title: "Description", text: g.description)
            }
            SettingsSection(title: "Economy", icon: "dollarsign.circle") {
                NumberRow(title: "Base cost", value: g.baseCost)
                NumberRow(title: "Output per second", value: g.baseOutput)
                SliderRow(title: "Cost growth per purchase", value: g.costGrowth, range: 1...2, step: 0.01, format: { "×\(Fmt.plain($0, 2))" })
                NumberRow(title: "Owned", value: store.ownedBinding(id), footnote: "Change how many you have right now")
            }
            Button(role: .destructive) {
                confirmDelete = true
            } label: {
                Label("Delete Generator", systemImage: "trash").frame(maxWidth: .infinity)
            }
            .buttonStyle(.liquid(tint: Color.red.opacity(0.5)))
            .confirmationDialog("Delete this generator?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    dismiss()
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(400))
                        store.config.generators.removeAll { $0.id == id }
                    }
                }
            }
        }
    }
}

// MARK: Upgrades

struct UpgradesList: View {
    @Environment(GameStore.self) private var store
    @State private var confirmReset = false

    var body: some View {
        let ups = store.config.upgrades
        let cfg = store.config
        SettingsPage(title: "Upgrades") {
            HStack(spacing: 10) {
                Button {
                    withAnimation { store.config.upgrades.append(UpgradeDef(name: "Upgrade \(ups.count + 1)")) }
                } label: {
                    Label("Add", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquidProminent)
                Button {
                    confirmReset = true
                } label: {
                    Label("Defaults", systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquid)
            }
            ForEach(Array(ups.enumerated()), id: \.element.id) { index, u in
                EditorListRow(
                    icon: u.icon,
                    title: u.name,
                    subtitle: "\(cfg.currencyIcon) \(cfg.format(u.cost)) · \(u.kind.label) \(Fmt.plain(u.value, 2))",
                    badge: .upgrade(u.id),
                    canMoveUp: index > 0,
                    canMoveDown: index < ups.count - 1,
                    onMove: { off in withAnimation { store.config.upgrades.moveElement(at: index, by: off) } },
                    route: .upgrade(u.id)
                )
            }
        }
        .confirmationDialog("Restore the default upgrades?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Restore Defaults", role: .destructive) { store.config.upgrades = Defaults.upgrades }
        }
    }
}

struct UpgradeEditor: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var confirmDelete = false

    var body: some View {
        let u = store.upgradeBinding(id)
        let gens = store.config.generators
        let targetBinding = Binding<String>(
            get: { u.wrappedValue.targetID ?? "" },
            set: { u.wrappedValue.targetID = $0.isEmpty ? nil : $0 }
        )
        let ownedBinding = Binding<Bool>(
            get: { store.state.upgrades.contains(id) },
            set: { if $0 { store.state.upgrades.insert(id) } else { store.state.upgrades.remove(id) } }
        )
        SettingsPage(title: u.wrappedValue.name) {
            SettingsSection(title: "Icon", icon: "photo") {
                AssetEditor(asset: u.icon, previewSize: 60)
            }
            SettingsSection(title: "Info", icon: "info.circle") {
                TextRow(title: "Name", text: u.name)
                TextRow(title: "Description", text: u.description)
            }
            SettingsSection(title: "Effect", icon: "wand.and.stars", footer: u.wrappedValue.kind.hint) {
                PickerRow(title: "Type", selection: u.kind, options: UpgradeKind.allCases, label: { $0.label }, scrollable: true)
                NumberRow(title: "Value", value: u.value)
                NumberRow(title: "Cost", value: u.cost)
            }
            SettingsSection(title: "Unlock", icon: "lock.open", footer: "Requires owning this many of the target generator, or this many generators in total when no target is set.") {
                HStack {
                    Text("Target")
                    Spacer()
                    GlassMenu(selection: targetBinding, options: [""] + gens.map(\.id), label: { tid in
                        tid.isEmpty ? "None" : (gens.first { $0.id == tid }?.name ?? "Missing")
                    })
                }
                HStack {
                    Text("Required count")
                    Spacer()
                    GlassStepper(value: u.requiredCount.asDouble, step: 1, range: 0...10_000)
                }
                ToggleRow(title: "Purchased", isOn: ownedBinding)
            }
            Button(role: .destructive) {
                confirmDelete = true
            } label: {
                Label("Delete Upgrade", systemImage: "trash").frame(maxWidth: .infinity)
            }
            .buttonStyle(.liquid(tint: Color.red.opacity(0.5)))
            .confirmationDialog("Delete this upgrade?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    dismiss()
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(400))
                        store.config.upgrades.removeAll { $0.id == id }
                        store.state.upgrades.remove(id)
                    }
                }
            }
        }
    }
}

// MARK: Achievements

struct AchievementsList: View {
    @Environment(GameStore.self) private var store
    @State private var confirmReset = false

    var body: some View {
        let list = store.config.achievements
        let cfg = store.config
        SettingsPage(title: "Achievements") {
            HStack(spacing: 10) {
                Button {
                    withAnimation { store.config.achievements.append(AchievementDef(name: "Achievement \(list.count + 1)")) }
                } label: {
                    Label("Add", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquidProminent)
                Button {
                    confirmReset = true
                } label: {
                    Label("Defaults", systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity)
                }
                .buttonStyle(.liquid)
            }
            ForEach(Array(list.enumerated()), id: \.element.id) { index, a in
                EditorListRow(
                    icon: a.icon,
                    title: a.name,
                    subtitle: "\(a.kind.label) ≥ \(cfg.format(a.threshold)) · +\(Fmt.plain(a.rewardPercent, 1))%",
                    badge: .achievement(a.id),
                    canMoveUp: index > 0,
                    canMoveDown: index < list.count - 1,
                    onMove: { off in withAnimation { store.config.achievements.moveElement(at: index, by: off) } },
                    route: .achievement(a.id)
                )
            }
        }
        .confirmationDialog("Restore the default achievements?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Restore Defaults", role: .destructive) { store.config.achievements = Defaults.achievements }
        }
    }
}

struct AchievementEditor: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var confirmDelete = false

    var body: some View {
        let a = store.achievementBinding(id)
        let gens = store.config.generators
        let targetBinding = Binding<String>(
            get: { a.wrappedValue.targetID ?? "" },
            set: { a.wrappedValue.targetID = $0.isEmpty ? nil : $0 }
        )
        let unlockedBinding = Binding<Bool>(
            get: { store.state.achievements.contains(id) },
            set: { if $0 { store.state.achievements.insert(id) } else { store.state.achievements.remove(id) } }
        )
        SettingsPage(title: a.wrappedValue.name) {
            SettingsSection(title: "Icon", icon: "photo") {
                AssetEditor(asset: a.icon, previewSize: 60)
            }
            SettingsSection(title: "Info", icon: "info.circle") {
                TextRow(title: "Name", text: a.name)
                TextRow(title: "Description", text: a.description)
            }
            SettingsSection(title: "Goal", icon: "flag.checkered") {
                PickerRow(title: "Type", selection: a.kind, options: AchievementKind.allCases, label: { $0.label }, scrollable: true)
                if a.wrappedValue.kind == .specificGenerator {
                    HStack {
                        Text("Generator")
                        Spacer()
                        GlassMenu(selection: targetBinding, options: [""] + gens.map(\.id), label: { tid in
                            tid.isEmpty ? "None" : (gens.first { $0.id == tid }?.name ?? "Missing")
                        })
                    }
                }
                NumberRow(title: "Threshold", value: a.threshold)
                SliderRow(title: "Production reward", value: a.rewardPercent, range: 0...50, step: 0.5, format: { "+\(Fmt.plain($0, 1))%" })
                ToggleRow(title: "Unlocked", isOn: unlockedBinding)
            }
            Button(role: .destructive) {
                confirmDelete = true
            } label: {
                Label("Delete Achievement", systemImage: "trash").frame(maxWidth: .infinity)
            }
            .buttonStyle(.liquid(tint: Color.red.opacity(0.5)))
            .confirmationDialog("Delete this achievement?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    dismiss()
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(400))
                        store.config.achievements.removeAll { $0.id == id }
                        store.state.achievements.remove(id)
                    }
                }
            }
        }
    }
}
