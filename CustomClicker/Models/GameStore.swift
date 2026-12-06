import SwiftUI
import Observation

struct UpgradeTotals {
    var clickMult: Double = 1
    var clickAdd: Double = 0
    var global: Double = 1
    var crit: Double = 0
    var cpsPercent: Double = 0
    var generator: [String: Double] = [:]
}

@MainActor
@Observable
final class GameStore {
    var config: GameConfig {
        didSet { configDirty = true }
    }
    var state: GameState
    var buffs: [Buff] = []
    var bonus: BonusSpawn?
    var toasts: [Toast] = []
    var offlineReport: Double?
    var shakeTrigger = 0

    let effects = EffectsEngine()
    let sound = SoundEngine()
    let haptics = HapticEngine()

    @ObservationIgnored private var configDirty = false
    @ObservationIgnored private var configSaveTimer: Double = 0
    @ObservationIgnored private var stateSaveTimer: Double = 0
    @ObservationIgnored private var achievementTimer: Double = 0
    @ObservationIgnored private var autoClickAccumulator: Double = 0
    @ObservationIgnored private var nextBonusAt = Date()
    @ObservationIgnored private var lastTick = Date()
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private var wasBackgrounded = false

    init() {
        let cfg = Persist.load(Persist.configURL, defaults: GameConfig()) ?? GameConfig()
        config = cfg
        if let saved = Persist.load(Persist.stateURL, defaults: GameState()) {
            state = saved
        } else {
            var fresh = GameState()
            fresh.currency = cfg.gameplay.startingAmount
            state = fresh
        }
        ImageStore.cleanup(keeping: cfg.referencedImages)
        scheduleNextBonus()
        applyOfflineEarnings()
        start()
    }

    // MARK: Loop

    func start() {
        loop?.cancel()
        lastTick = Date()
        loop = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(50))
                self?.tick()
            }
        }
    }

    private func tick() {
        let now = Date()
        let dt = min(max(now.timeIntervalSince(lastTick), 0), 1)
        lastTick = now

        let rate = cps
        if rate > 0 { earn(rate * dt) }
        state.playTime += dt
        if rate > state.highestCPS { state.highestCPS = rate }

        if config.gameplay.autoClick && config.gameplay.autoClickRate > 0 {
            autoClickAccumulator += dt * config.gameplay.autoClickRate
            while autoClickAccumulator >= 1 {
                autoClickAccumulator -= 1
                let v = clickValue
                earn(v)
                state.handmade += v
            }
        }

        if buffs.contains(where: { $0.endsAt <= now }) {
            buffs.removeAll { $0.endsAt <= now }
        }

        updateBonus(now)

        achievementTimer += dt
        if achievementTimer >= 0.5 {
            achievementTimer = 0
            checkAchievements()
        }

        stateSaveTimer += dt
        if stateSaveTimer >= 5 {
            stateSaveTimer = 0
            saveState()
        }

        if configDirty {
            configSaveTimer += dt
            if configSaveTimer >= 0.8 {
                configSaveTimer = 0
                saveConfig()
            }
        }
    }

    func handleScene(_ phase: ScenePhase) {
        switch phase {
        case .background:
            wasBackgrounded = true
            saveState()
            saveConfig()
        case .active:
            if wasBackgrounded {
                wasBackgrounded = false
                applyOfflineEarnings()
            }
            lastTick = Date()
        default:
            break
        }
    }

    func saveState() {
        state.lastSave = Date()
        Persist.save(state, to: Persist.stateURL)
    }

    func saveConfig() {
        configDirty = false
        Persist.save(config, to: Persist.configURL)
    }

    // MARK: Economy

    var upgradeTotals: UpgradeTotals {
        var t = UpgradeTotals()
        for u in config.upgrades where state.upgrades.contains(u.id) {
            switch u.kind {
            case .clickMultiplier: t.clickMult *= u.value
            case .clickAdd: t.clickAdd += u.value
            case .globalMultiplier: t.global *= u.value
            case .critChance: t.crit += u.value / 100
            case .cpsToClick: t.cpsPercent += u.value
            case .generatorMultiplier:
                if let target = u.targetID {
                    t.generator[target, default: 1] *= u.value
                }
            }
        }
        return t
    }

    var achievementMultiplier: Double {
        let pct = config.achievements.filter { state.achievements.contains($0.id) }.reduce(0) { $0 + $1.rewardPercent }
        return 1 + pct / 100
    }

    var prestigeMultiplier: Double {
        guard config.gameplay.prestigeEnabled else { return 1 }
        return 1 + state.prestigePoints * config.gameplay.prestigeBonus / 100
    }

    var permanentMultiplier: Double {
        config.gameplay.globalMultiplier * upgradeTotals.global * achievementMultiplier * prestigeMultiplier
    }

    var productionBuff: Double {
        buffs.filter { $0.kind == .frenzy }.reduce(1) { $0 * $1.multiplier }
    }

    var clickBuff: Double {
        buffs.filter { $0.kind == .clickFrenzy }.reduce(1) { $0 * $1.multiplier }
    }

    func output(of g: GeneratorDef, totals: UpgradeTotals? = nil) -> Double {
        let t = totals ?? upgradeTotals
        return g.baseOutput * (t.generator[g.id] ?? 1) * permanentMultiplier
    }

    var baseCPS: Double {
        let t = upgradeTotals
        let perm = config.gameplay.globalMultiplier * t.global * achievementMultiplier * prestigeMultiplier
        var sum = 0.0
        for g in config.generators {
            let n = Double(state.owned[g.id] ?? 0)
            if n > 0 { sum += n * g.baseOutput * (t.generator[g.id] ?? 1) }
        }
        return sum * perm
    }

    var cps: Double { baseCPS * productionBuff }

    var clickValue: Double {
        let t = upgradeTotals
        let perm = config.gameplay.globalMultiplier * achievementMultiplier * prestigeMultiplier
        let base = (config.gameplay.baseClick + t.clickAdd) * t.clickMult * perm
        let fromCPS = cps * (config.gameplay.clickCPSPercent + t.cpsPercent) / 100
        return (base + fromCPS) * clickBuff
    }

    var critChance: Double {
        guard config.effects.crits else { return 0 }
        return min(1, config.effects.critChance + upgradeTotals.crit)
    }

    var totalOwned: Int {
        config.generators.reduce(0) { $0 + (state.owned[$1.id] ?? 0) }
    }

    func earn(_ amount: Double) {
        guard amount.isFinite, amount > 0 else { return }
        state.currency += amount
        state.totalEarned += amount
        state.allTimeEarned += amount
    }

    // MARK: Clicking

    func click(at point: CGPoint) {
        var value = clickValue
        let crit = critChance > 0 && Double.random(in: 0..<1) < critChance
        if crit { value *= config.effects.critMultiplier }
        earn(value)
        state.handmade += value
        state.clicks += 1
        state.allTimeClicks += 1
        effects.spawnClick(at: point, text: floatingText(value, crit: crit), crit: crit, config: config)
        if crit && config.effects.critShake { shakeTrigger += 1 }
        haptics.click(config.feedback, crit: crit)
        sound.playClick(config.feedback)
    }

    func floatingText(_ value: Double, crit: Bool) -> String {
        let t = config.effects.floatingTemplate
            .replacingOccurrences(of: "{n}", with: config.format(value))
            .replacingOccurrences(of: "{icon}", with: config.currencyIcon)
            .replacingOccurrences(of: "{name}", with: config.currencyName)
        return crit ? "\(config.effects.critText) \(t)" : t
    }

    // MARK: Generators

    func owned(_ g: GeneratorDef) -> Int { state.owned[g.id] ?? 0 }

    func cost(of g: GeneratorDef, count n: Int) -> Double {
        let owned = Double(owned(g))
        let r = max(g.costGrowth, 1)
        if abs(r - 1) < 1e-9 { return g.baseCost * Double(n) }
        return g.baseCost * pow(r, owned) * (pow(r, Double(n)) - 1) / (r - 1)
    }

    func maxAffordable(_ g: GeneratorDef) -> Int {
        let r = max(g.costGrowth, 1)
        let first = g.baseCost * pow(r, Double(owned(g)))
        if first <= 0 { return 100 }
        guard state.currency >= first else { return 0 }
        if abs(r - 1) < 1e-9 { return Int(min(state.currency / g.baseCost, 1_000_000)) }
        let n = floor(log(state.currency * (r - 1) / first + 1) / log(r))
        return Int(min(max(n, 0), 1_000_000))
    }

    func buyCount(_ g: GeneratorDef, _ amount: BuyAmount) -> Int {
        amount == .max ? max(1, maxAffordable(g)) : amount.count
    }

    func sellCount(_ g: GeneratorDef, _ amount: BuyAmount) -> Int {
        amount == .max ? owned(g) : min(amount.count, owned(g))
    }

    func sellValue(_ g: GeneratorDef, count n: Int) -> Double {
        let o = owned(g)
        let k = min(n, o)
        guard k > 0 else { return 0 }
        let r = max(g.costGrowth, 1)
        let start = Double(o - k)
        let total: Double
        if abs(r - 1) < 1e-9 {
            total = g.baseCost * Double(k)
        } else {
            total = g.baseCost * pow(r, start) * (pow(r, Double(k)) - 1) / (r - 1)
        }
        return total * config.gameplay.sellRefund
    }

    func buy(_ g: GeneratorDef, count n: Int) {
        guard n > 0 else { return }
        let c = cost(of: g, count: n)
        guard state.currency >= c else {
            haptics.error(config.feedback)
            return
        }
        state.currency -= c
        state.owned[g.id, default: 0] += n
        purchased()
    }

    func sell(_ g: GeneratorDef, count n: Int) {
        let k = min(n, owned(g))
        guard k > 0 else { return }
        let v = sellValue(g, count: k)
        state.owned[g.id] = owned(g) - k
        state.currency += v
        purchased()
    }

    func isGeneratorVisible(_ g: GeneratorDef, index: Int) -> Bool {
        if index == 0 || owned(g) > 0 { return true }
        if state.totalEarned >= g.baseCost * 0.5 { return true }
        let prev = config.generators[index - 1]
        return owned(prev) > 0
    }

    // MARK: Upgrades

    func isUnlocked(_ u: UpgradeDef) -> Bool {
        guard u.requiredCount > 0 else { return true }
        if let t = u.targetID, let g = config.generators.first(where: { $0.id == t }) {
            return owned(g) >= u.requiredCount
        }
        return totalOwned >= u.requiredCount
    }

    var availableUpgrades: [UpgradeDef] {
        config.upgrades
            .filter { !state.upgrades.contains($0.id) && isUnlocked($0) }
            .sorted { $0.cost < $1.cost }
    }

    var affordableUpgradeCount: Int {
        availableUpgrades.filter { $0.cost <= state.currency }.count
    }

    func buy(_ u: UpgradeDef) {
        guard !state.upgrades.contains(u.id), state.currency >= u.cost else {
            haptics.error(config.feedback)
            return
        }
        state.currency -= u.cost
        state.upgrades.insert(u.id)
        purchased()
    }

    private func purchased() {
        haptics.purchase(config.feedback)
        sound.playPurchase(config.feedback)
    }

    // MARK: Achievements

    func progressValue(_ a: AchievementDef) -> Double {
        switch a.kind {
        case .earned: state.allTimeEarned
        case .clicks: Double(state.allTimeClicks)
        case .generators: Double(totalOwned)
        case .specificGenerator: Double(state.owned[a.targetID ?? ""] ?? 0)
        case .cps: cps
        case .bonuses: Double(state.bonusesClicked)
        case .upgrades: Double(state.upgrades.count)
        }
    }

    func checkAchievements() {
        for a in config.achievements where !state.achievements.contains(a.id) {
            if progressValue(a) >= a.threshold {
                state.achievements.insert(a.id)
                pushToast(Toast(icon: a.icon, title: "Achievement unlocked", message: a.name))
                haptics.success(config.feedback)
            }
        }
    }

    // MARK: Toasts

    func pushToast(_ t: Toast) {
        toasts.append(t)
        if toasts.count > 4 { toasts.removeFirst(toasts.count - 4) }
        let id = t.id
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2.8))
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                self?.toasts.removeAll { $0.id == id }
            }
        }
    }

    // MARK: Bonus

    func scheduleNextBonus() {
        let b = config.bonus
        let lo = max(1, min(b.minInterval, b.maxInterval))
        let hi = max(lo, b.maxInterval)
        nextBonusAt = Date().addingTimeInterval(Double.random(in: lo...hi))
    }

    private func updateBonus(_ now: Date) {
        guard config.bonus.enabled else {
            if bonus != nil { bonus = nil }
            return
        }
        if let b = bonus {
            if now.timeIntervalSince(b.spawnedAt) > config.bonus.lifetime {
                bonus = nil
                scheduleNextBonus()
            }
        } else if now >= nextBonusAt {
            spawnBonus()
        }
    }

    func spawnBonus() {
        bonus = BonusSpawn(position: CGPoint(x: Double.random(in: 0.15...0.85), y: Double.random(in: 0.22...0.72)), spawnedAt: Date())
    }

    func collectBonus() {
        guard bonus != nil else { return }
        bonus = nil
        scheduleNextBonus()
        state.bonusesClicked += 1
        let b = config.bonus
        var effect = b.effect
        if effect == .random { effect = [.frenzy, .lucky, .clickFrenzy].randomElement() ?? .frenzy }
        let message: String
        switch effect {
        case .frenzy, .random:
            buffs.removeAll { $0.kind == .frenzy }
            buffs.append(Buff(kind: .frenzy, multiplier: b.frenzyMultiplier, endsAt: Date().addingTimeInterval(b.frenzyDuration), duration: b.frenzyDuration))
            message = b.frenzyText.replacingOccurrences(of: "{m}", with: Fmt.plain(b.frenzyMultiplier, 1))
        case .lucky:
            let gain = baseCPS * b.luckySeconds + clickValue * 13
            earn(gain)
            message = b.luckyText.replacingOccurrences(of: "{n}", with: config.format(gain))
        case .clickFrenzy:
            buffs.removeAll { $0.kind == .clickFrenzy }
            buffs.append(Buff(kind: .clickFrenzy, multiplier: b.clickFrenzyMultiplier, endsAt: Date().addingTimeInterval(b.clickFrenzyDuration), duration: b.clickFrenzyDuration))
            message = b.clickFrenzyText.replacingOccurrences(of: "{m}", with: Fmt.plain(b.clickFrenzyMultiplier, 1))
        }
        pushToast(Toast(icon: b.asset, title: message, message: ""))
        haptics.success(config.feedback)
        sound.playPurchase(config.feedback)
    }

    // MARK: Offline

    func applyOfflineEarnings() {
        guard config.gameplay.offline else { return }
        let elapsed = min(Date().timeIntervalSince(state.lastSave), config.gameplay.offlineMaxHours * 3600)
        guard elapsed > 30 else { return }
        let gain = baseCPS * elapsed * config.gameplay.offlineRate
        if gain > 0 {
            earn(gain)
            offlineReport = gain
        }
        state.lastSave = Date()
    }

    // MARK: Prestige

    var prestigeGain: Double {
        guard config.gameplay.prestigeEnabled, config.gameplay.prestigeRequirement > 0 else { return 0 }
        let total = floor(cbrt(state.allTimeEarned / config.gameplay.prestigeRequirement))
        return max(0, total - state.prestigePoints)
    }

    func prestige() {
        let gain = prestigeGain
        guard gain > 0 else { return }
        var s = GameState()
        s.allTimeEarned = state.allTimeEarned
        s.allTimeClicks = state.allTimeClicks
        s.achievements = state.achievements
        s.bonusesClicked = state.bonusesClicked
        s.highestCPS = state.highestCPS
        s.playTime = state.playTime
        s.startDate = state.startDate
        s.prestigePoints = state.prestigePoints + gain
        s.prestigeCount = state.prestigeCount + 1
        s.currency = config.gameplay.startingAmount
        state = s
        buffs = []
        saveState()
        haptics.success(config.feedback)
    }

    // MARK: Reset

    func resetProgress() {
        var s = GameState()
        s.currency = config.gameplay.startingAmount
        state = s
        buffs = []
        bonus = nil
        scheduleNextBonus()
        saveState()
    }

    func resetCustomization() {
        config = GameConfig()
        saveConfig()
        ImageStore.cleanup(keeping: [])
    }
}
