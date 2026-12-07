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

struct DerivedStats {
    var totals = UpgradeTotals()
    var permanent: Double = 1
    var clickBase: Double = 1
    var baseCPS: Double = 0
    var totalOwned: Int = 0
    var available: [UpgradeDef] = []
    var critChance: Double = 0
    var achievementMultiplier: Double = 1
    var prestigeMultiplier: Double = 1
}

@MainActor
@Observable
final class GameStore {
    private var configStorage: GameConfig
    private var stateStorage: GameState

    var config: GameConfig {
        get { configStorage }
        set {
            configStorage = newValue
            derivedCache = nil
        }
    }

    var state: GameState {
        get { stateStorage }
        set {
            let old = stateStorage
            stateStorage = newValue
            if old.owned != newValue.owned || old.upgrades != newValue.upgrades
                || old.achievements != newValue.achievements || old.prestigePoints != newValue.prestigePoints {
                derivedCache = nil
            }
        }
    }

    var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    var buffs: [Buff] = []
    var bonus: BonusSpawn?
    var toasts: [Toast] = []
    var offlineReport: Double?
    var shakeTrigger = 0

    let effects = EffectsEngine()
    let sound = SoundEngine()
    let haptics = HapticEngine()

    @ObservationIgnored private var savedConfig = GameConfig()
    @ObservationIgnored private var configSaveTimer: Double = 0
    @ObservationIgnored private var stateSaveTimer: Double = 0
    @ObservationIgnored private var achievementTimer: Double = 0
    @ObservationIgnored private var autoClickAccumulator: Double = 0
    @ObservationIgnored private var nextBonusAt = Date()
    @ObservationIgnored private var lastTick = Date()
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private var wasBackgrounded = false
    @ObservationIgnored private var derivedCache: DerivedStats?
    @ObservationIgnored private var powerWatch: Task<Void, Never>?

    init() {
        let cfg = Persist.load(Persist.configURL, defaults: GameConfig()) ?? GameConfig()
        configStorage = cfg
        savedConfig = cfg
        if let saved = Persist.load(Persist.stateURL, defaults: GameState()) {
            stateStorage = saved
        } else {
            var fresh = GameState()
            fresh.currency = cfg.gameplay.startingAmount
            stateStorage = fresh
        }
        ImageStore.cleanup(keeping: cfg.referencedImages)
        scheduleNextBonus()
        applyOfflineEarnings()
        start()
        powerWatch = Task { @MainActor [weak self] in
            for await _ in NotificationCenter.default.notifications(named: .NSProcessInfoPowerStateDidChange) {
                self?.lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
        }
    }

    var backgroundFPS: Double {
        let p = config.performance
        return p.autoLowPower && lowPower ? min(p.backgroundFPS, 20) : p.backgroundFPS
    }

    var effectsFPS: Double {
        let p = config.performance
        return p.autoLowPower && lowPower ? min(p.effectsFPS, 30) : p.effectsFPS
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
        var st = stateStorage
        if rate > 0 { Self.add(rate * dt, to: &st) }
        st.playTime += dt
        if rate > st.highestCPS { st.highestCPS = rate }

        if config.gameplay.autoClick && config.gameplay.autoClickRate > 0 {
            autoClickAccumulator += dt * config.gameplay.autoClickRate
            if autoClickAccumulator >= 1 {
                let n = floor(autoClickAccumulator)
                autoClickAccumulator -= n
                let v = clickValue * n
                Self.add(v, to: &st)
                st.handmade += v
            }
        }
        stateStorage = st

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

        configSaveTimer += dt
        if configSaveTimer >= 1 {
            configSaveTimer = 0
            if configStorage != savedConfig { saveConfig() }
        }
    }

    private static func add(_ amount: Double, to st: inout GameState) {
        guard amount.isFinite, amount > 0 else { return }
        st.currency += amount
        st.totalEarned += amount
        st.allTimeEarned += amount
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
        savedConfig = config
        Persist.save(config, to: Persist.configURL)
    }

    // MARK: Economy

    private var derived: DerivedStats {
        _ = configStorage.decimals
        _ = stateStorage.clicks
        if let d = derivedCache { return d }
        let d = computeDerived()
        derivedCache = d
        return d
    }

    private func computeDerived() -> DerivedStats {
        let cfg = configStorage
        let st = stateStorage
        var d = DerivedStats()
        var t = UpgradeTotals()
        for u in cfg.upgrades where st.upgrades.contains(u.id) {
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
        d.totals = t
        let pct = cfg.achievements.reduce(0.0) { st.achievements.contains($1.id) ? $0 + $1.rewardPercent : $0 }
        d.achievementMultiplier = 1 + pct / 100
        d.prestigeMultiplier = cfg.gameplay.prestigeEnabled ? 1 + st.prestigePoints * cfg.gameplay.prestigeBonus / 100 : 1
        let shared = cfg.gameplay.globalMultiplier * d.achievementMultiplier * d.prestigeMultiplier
        d.permanent = shared * t.global
        d.clickBase = (cfg.gameplay.baseClick + t.clickAdd) * t.clickMult * shared
        var sum = 0.0
        var owned = 0
        for g in cfg.generators {
            let n = st.owned[g.id] ?? 0
            owned += n
            if n > 0 { sum += Double(n) * g.baseOutput * (t.generator[g.id] ?? 1) }
        }
        d.baseCPS = sum * d.permanent
        d.totalOwned = owned
        d.critChance = cfg.effects.crits ? min(1, cfg.effects.critChance + t.crit) : 0
        d.available = cfg.upgrades
            .filter { u in
                guard !st.upgrades.contains(u.id) else { return false }
                guard u.requiredCount > 0 else { return true }
                if let tid = u.targetID, cfg.generators.contains(where: { $0.id == tid }) {
                    return (st.owned[tid] ?? 0) >= u.requiredCount
                }
                return owned >= u.requiredCount
            }
            .sorted { $0.cost < $1.cost }
        return d
    }

    var upgradeTotals: UpgradeTotals { derived.totals }
    var achievementMultiplier: Double { derived.achievementMultiplier }
    var prestigeMultiplier: Double { derived.prestigeMultiplier }
    var permanentMultiplier: Double { derived.permanent }

    var productionBuff: Double {
        buffs.isEmpty ? 1 : buffs.filter { $0.kind == .frenzy }.reduce(1) { $0 * $1.multiplier }
    }

    var clickBuff: Double {
        buffs.isEmpty ? 1 : buffs.filter { $0.kind == .clickFrenzy }.reduce(1) { $0 * $1.multiplier }
    }

    func output(of g: GeneratorDef) -> Double {
        let d = derived
        return g.baseOutput * (d.totals.generator[g.id] ?? 1) * d.permanent
    }

    var baseCPS: Double { derived.baseCPS }

    var cps: Double { derived.baseCPS * productionBuff }

    var clickValue: Double {
        let d = derived
        let fromCPS = cps * (configStorage.gameplay.clickCPSPercent + d.totals.cpsPercent) / 100
        return (d.clickBase + fromCPS) * clickBuff
    }

    var critChance: Double { derived.critChance }

    var totalOwned: Int { derived.totalOwned }

    func earn(_ amount: Double) {
        guard amount.isFinite, amount > 0 else { return }
        var st = stateStorage
        Self.add(amount, to: &st)
        stateStorage = st
    }

    // MARK: Clicking

    func click(at point: CGPoint) {
        var value = clickValue
        let crit = critChance > 0 && Double.random(in: 0..<1) < critChance
        if crit { value *= config.effects.critMultiplier }
        var st = stateStorage
        Self.add(value, to: &st)
        st.handmade += value
        st.clicks += 1
        st.allTimeClicks += 1
        stateStorage = st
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

    var availableUpgrades: [UpgradeDef] { derived.available }

    var affordableUpgradeCount: Int {
        let money = stateStorage.currency
        var n = 0
        for u in derived.available {
            if u.cost <= money { n += 1 } else { break }
        }
        return n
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
        var unlocked: [AchievementDef] = []
        for a in configStorage.achievements where !stateStorage.achievements.contains(a.id) {
            if progressValue(a) >= a.threshold { unlocked.append(a) }
        }
        guard !unlocked.isEmpty else { return }
        var st = stateStorage
        for a in unlocked { st.achievements.insert(a.id) }
        state = st
        for a in unlocked.prefix(3) {
            pushToast(Toast(icon: a.icon, title: "Achievement unlocked", message: a.name))
        }
        haptics.success(configStorage.feedback)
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
