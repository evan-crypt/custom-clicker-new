import SwiftUI

enum NumberStyle: String, Codable, CaseIterable {
    case short, words, full, scientific
    var label: String {
        switch self {
        case .short: "1.2M"
        case .words: "1.2 million"
        case .full: "1,200,000"
        case .scientific: "1.2e6"
        }
    }
}

enum VisualSource: String, Codable, CaseIterable {
    case emoji, symbol, image
    var label: String {
        switch self {
        case .emoji: "Emoji"
        case .symbol: "Symbol"
        case .image: "Photo"
        }
    }
}

struct VisualAsset: Codable, Equatable, Hashable {
    var source: VisualSource = .emoji
    var emoji: String = "🍪"
    var symbol: String = "star.fill"
    var symbolColor: RGBA = RGBA(1, 0.78, 0.35)
    var imageFile: String? = nil

    static func emoji(_ e: String) -> VisualAsset { VisualAsset(source: .emoji, emoji: e) }
    static func symbol(_ s: String, _ c: RGBA) -> VisualAsset { VisualAsset(source: .symbol, symbol: s, symbolColor: c) }
}

enum ClickerShape: String, Codable, CaseIterable {
    case none, circle, rounded, hexagon, diamond, star, heart
    var label: String {
        switch self {
        case .none: "None"
        case .circle: "Circle"
        case .rounded: "Rounded"
        case .hexagon: "Hexagon"
        case .diamond: "Diamond"
        case .star: "Star"
        case .heart: "Heart"
        }
    }
    func shape(corner: Double) -> AnyShape {
        switch self {
        case .none: AnyShape(Rectangle())
        case .circle: AnyShape(Circle())
        case .rounded: AnyShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        case .hexagon: AnyShape(PolygonShape(sides: 6))
        case .diamond: AnyShape(PolygonShape(sides: 4))
        case .star: AnyShape(StarShape())
        case .heart: AnyShape(HeartShape())
        }
    }
}

struct ClickerConfig: Codable, Equatable {
    var asset = VisualAsset.emoji("🍪")
    var size: Double = 230
    var shape: ClickerShape = .none
    var cornerRadius: Double = 48
    var imageFill: Bool = true
    var rotation: Double = 0
    var opacity: Double = 1
    var verticalOffset: Double = 0
    var pressScale: Double = 0.9
    var bounce: Double = 0.5
    var wobble: Bool = true
    var pulse: Bool = true
    var pulseAmount: Double = 0.025
    var pulseSpeed: Double = 0.8
    var spin: Bool = false
    var spinSpeed: Double = 12
    var glow: Bool = true
    var glowColor = RGBA(1, 0.72, 0.3, 0.7)
    var glowRadius: Double = 34
    var shadow: Bool = true
    var shadowOpacity: Double = 0.35
    var shadowRadius: Double = 16
    var border: Bool = false
    var borderWidth: Double = 4
    var borderColor = RGBA(1, 1, 1, 0.85)
    var glassPlate: Bool = false
    var glassPlatePadding: Double = 26
}

enum BackgroundStyle: String, Codable, CaseIterable {
    case solid, gradient, mesh, image
    var label: String {
        switch self {
        case .solid: "Solid"
        case .gradient: "Gradient"
        case .mesh: "Mesh"
        case .image: "Photo"
        }
    }
}

struct BackgroundConfig: Codable, Equatable {
    var style: BackgroundStyle = .mesh
    var color1 = RGBA(0.42, 0.24, 0.13)
    var color2 = RGBA(0.13, 0.07, 0.05)
    var color3 = RGBA(0.78, 0.46, 0.2)
    var gradientAngle: Double = 90
    var radial: Bool = false
    var meshAnimated: Bool = true
    var meshSpeed: Double = 0.35
    var imageFile: String? = nil
    var imageBlur: Double = 0
    var imageDim: Double = 0.25
    var vignette: Bool = true
    var vignetteStrength: Double = 0.45
    var rays: Bool = true
    var rayColor = RGBA(1, 0.88, 0.6, 0.16)
    var rayCount: Double = 14
    var raySpeed: Double = 8
    var raySize: Double = 1.7
    var rain: Bool = true
    var rainUseCurrencyIcon: Bool = true
    var rainEmoji: String = "🍪"
    var rainCount: Double = 12
    var rainSpeed: Double = 55
    var rainSize: Double = 26
    var rainOpacity: Double = 0.3
}

enum AppearanceMode: String, Codable, CaseIterable {
    case system, light, dark
    var label: String { rawValue.capitalized }
    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

enum FontDesignOption: String, Codable, CaseIterable {
    case standard, rounded, serif, mono
    var label: String {
        switch self {
        case .standard: "Default"
        case .rounded: "Rounded"
        case .serif: "Serif"
        case .mono: "Mono"
        }
    }
    var design: Font.Design {
        switch self {
        case .standard: .default
        case .rounded: .rounded
        case .serif: .serif
        case .mono: .monospaced
        }
    }
}

enum FontWeightOption: String, Codable, CaseIterable {
    case regular, medium, semibold, bold, heavy, black
    var label: String { rawValue.capitalized }
    var weight: Font.Weight {
        switch self {
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        case .black: .black
        }
    }
}

enum GlassVariant: String, Codable, CaseIterable {
    case regular, clear
    var label: String { rawValue.capitalized }
}

struct ThemeConfig: Codable, Equatable {
    var appearance: AppearanceMode = .dark
    var accent = RGBA(1, 0.68, 0.28)
    var textColor = RGBA(1, 1, 1)
    var secondaryText = RGBA(1, 1, 1, 0.7)
    var fontDesign: FontDesignOption = .rounded
    var fontWeight: FontWeightOption = .heavy
    var counterSize: Double = 46
    var glassVariant: GlassVariant = .regular
    var glassInteractive: Bool = true
    var glassTinted: Bool = false
    var glassTint = RGBA(1, 0.68, 0.28)
    var glassTintStrength: Double = 0.25
    var cornerRadius: Double = 24
    var fullGlassDetail: Bool = false
}

struct PerformanceConfig: Codable, Equatable {
    var backgroundFPS: Double = 30
    var effectsFPS: Double = 60
    var autoLowPower: Bool = true
    var maxParticles: Double = 160
}

struct EffectsConfig: Codable, Equatable {
    var floatingText: Bool = true
    var floatingTemplate: String = "+{n}"
    var floatingColor = RGBA(1, 1, 1)
    var floatingSize: Double = 28
    var floatingRise: Double = 130
    var floatingDuration: Double = 1.0
    var particles: Bool = true
    var particleEmojis: String = "🍪"
    var particleUseClicker: Bool = false
    var particleCount: Double = 4
    var particleSize: Double = 22
    var particleSpeed: Double = 280
    var particleGravity: Double = 950
    var particleLifetime: Double = 1.2
    var particleSpin: Bool = true
    var ripple: Bool = true
    var rippleColor = RGBA(1, 1, 1, 0.55)
    var crits: Bool = true
    var critChance: Double = 0.04
    var critMultiplier: Double = 10
    var critText: String = "CRIT!"
    var critColor = RGBA(1, 0.84, 0.2)
    var critShake: Bool = true
}

enum HapticStyle: String, Codable, CaseIterable {
    case light, medium, heavy, soft, rigid
    var label: String { rawValue.capitalized }
}

struct FeedbackConfig: Codable, Equatable {
    var haptics: Bool = true
    var clickHaptic: HapticStyle = .light
    var hapticIntensity: Double = 0.7
    var purchaseHaptic: Bool = true
    var sound: Bool = false
    var clickSoundID: Int = 1104
    var useCustomClickSound: Bool = false
    var customClickSound: String? = nil
    var purchaseSoundID: Int = 1057
    var useCustomPurchaseSound: Bool = false
    var customPurchaseSound: String? = nil
    var volume: Double = 0.8
}

enum CounterPlacement: String, Codable, CaseIterable {
    case top, center
    var label: String {
        switch self {
        case .top: "Top"
        case .center: "Above Clicker"
        }
    }
}

struct LayoutConfig: Codable, Equatable {
    var counterPlacement: CounterPlacement = .top
    var showTitle: Bool = true
    var showPerSecond: Bool = true
    var showPerClick: Bool = false
    var showCurrencyName: Bool = true
    var showIconInCounter: Bool = false
    var counterGlass: Bool = true
    var barLabels: Bool = true
    var shopLabel: String = "Shop"
    var shopIcon: String = "storefront.fill"
    var upgradesLabel: String = "Upgrades"
    var upgradesIcon: String = "arrow.up.circle.fill"
    var statsLabel: String = "Stats"
    var statsIcon: String = "chart.bar.fill"
    var customizeLabel: String = "Customize"
    var customizeIcon: String = "paintbrush.fill"
    var ticker: Bool = false
    var tickerSpeed: Double = 45
    var tickerMessages: [String] = [
        "Local baker discovers infinite dough. Scientists baffled.",
        "Experts agree: tapping is good for you.",
        "Your {currency} empire is the talk of the town.",
        "Breaking: everything here is customizable."
    ]
}

struct GameplayConfig: Codable, Equatable {
    var startingAmount: Double = 0
    var baseClick: Double = 1
    var clickCPSPercent: Double = 0
    var globalMultiplier: Double = 1
    var offline: Bool = true
    var offlineRate: Double = 0.5
    var offlineMaxHours: Double = 8
    var autoClick: Bool = false
    var autoClickRate: Double = 1
    var sellRefund: Double = 0.5
    var prestigeEnabled: Bool = true
    var prestigeName: String = "Ascend"
    var prestigeCurrency: String = "Stars"
    var prestigeIcon: String = "⭐️"
    var prestigeRequirement: Double = 1_000_000_000
    var prestigeBonus: Double = 1
}

enum BonusEffect: String, Codable, CaseIterable {
    case random, frenzy, lucky, clickFrenzy
    var label: String {
        switch self {
        case .random: "Random"
        case .frenzy: "Frenzy"
        case .lucky: "Lucky"
        case .clickFrenzy: "Click Frenzy"
        }
    }
}

struct BonusConfig: Codable, Equatable {
    var enabled: Bool = true
    var asset = VisualAsset.emoji("🌟")
    var size: Double = 72
    var minInterval: Double = 60
    var maxInterval: Double = 180
    var lifetime: Double = 12
    var effect: BonusEffect = .random
    var frenzyMultiplier: Double = 7
    var frenzyDuration: Double = 30
    var luckySeconds: Double = 600
    var clickFrenzyMultiplier: Double = 77
    var clickFrenzyDuration: Double = 13
    var glow: Bool = true
    var glowColor = RGBA(1, 0.9, 0.4, 0.9)
    var frenzyText: String = "Frenzy! Production x{m}"
    var luckyText: String = "Lucky! +{n}"
    var clickFrenzyText: String = "Click Frenzy! Clicks x{m}"
}

struct GeneratorDef: Codable, Equatable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var name: String = "New Generator"
    var description: String = ""
    var icon = VisualAsset.emoji("⚙️")
    var baseCost: Double = 100
    var baseOutput: Double = 1
    var costGrowth: Double = 1.15
}

enum UpgradeKind: String, Codable, CaseIterable {
    case clickMultiplier, clickAdd, generatorMultiplier, globalMultiplier, critChance, cpsToClick
    var label: String {
        switch self {
        case .clickMultiplier: "Click ×"
        case .clickAdd: "Click +"
        case .generatorMultiplier: "Generator ×"
        case .globalMultiplier: "Global ×"
        case .critChance: "Crit %"
        case .cpsToClick: "% of /s per click"
        }
    }
    var hint: String {
        switch self {
        case .clickMultiplier: "Multiplies click value by Value."
        case .clickAdd: "Adds Value to the base click."
        case .generatorMultiplier: "Multiplies the target generator's output by Value."
        case .globalMultiplier: "Multiplies all production by Value."
        case .critChance: "Adds Value percent crit chance."
        case .cpsToClick: "Each click also gives Value percent of your per-second output."
        }
    }
}

struct UpgradeDef: Codable, Equatable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var name: String = "New Upgrade"
    var description: String = ""
    var icon = VisualAsset.emoji("⬆️")
    var cost: Double = 1000
    var kind: UpgradeKind = .clickMultiplier
    var value: Double = 2
    var targetID: String? = nil
    var requiredCount: Int = 0
}

enum AchievementKind: String, Codable, CaseIterable {
    case earned, clicks, generators, specificGenerator, cps, bonuses, upgrades
    var label: String {
        switch self {
        case .earned: "Total earned"
        case .clicks: "Clicks"
        case .generators: "Generators owned"
        case .specificGenerator: "Specific generator"
        case .cps: "Per second"
        case .bonuses: "Bonuses caught"
        case .upgrades: "Upgrades bought"
        }
    }
}

struct AchievementDef: Codable, Equatable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var name: String = "New Achievement"
    var description: String = ""
    var icon = VisualAsset.emoji("🏆")
    var kind: AchievementKind = .earned
    var threshold: Double = 1000
    var targetID: String? = nil
    var rewardPercent: Double = 1
}

struct GameConfig: Codable, Equatable {
    var gameTitle: String = "Custom Clicker"
    var currencyName: String = "Cookies"
    var currencyIcon: String = "🍪"
    var perSecondLabel: String = "per second"
    var perClickLabel: String = "per click"
    var numberStyle: NumberStyle = .short
    var decimals: Int = 2
    var clicker = ClickerConfig()
    var background = BackgroundConfig()
    var theme = ThemeConfig()
    var effects = EffectsConfig()
    var feedback = FeedbackConfig()
    var layout = LayoutConfig()
    var gameplay = GameplayConfig()
    var bonus = BonusConfig()
    var performance = PerformanceConfig()
    var generators: [GeneratorDef] = Defaults.generators
    var upgrades: [UpgradeDef] = Defaults.upgrades
    var achievements: [AchievementDef] = Defaults.achievements

    func format(_ v: Double, whole: Bool = false) -> String {
        Fmt.number(v, style: numberStyle, decimals: decimals, whole: whole)
    }

    var referencedImages: Set<String> {
        var s = Set<String>()
        func add(_ a: VisualAsset) { if let f = a.imageFile { s.insert(f) } }
        add(clicker.asset)
        add(bonus.asset)
        if let f = background.imageFile { s.insert(f) }
        generators.forEach { add($0.icon) }
        upgrades.forEach { add($0.icon) }
        achievements.forEach { add($0.icon) }
        return s
    }
}
