import Foundation

enum Defaults {
    static let generators: [GeneratorDef] = [
        GeneratorDef(id: "gen.tapper", name: "Tapper", description: "A tiny helper that taps for you.", icon: .emoji("👆"), baseCost: 15, baseOutput: 0.1),
        GeneratorDef(id: "gen.baker", name: "Baker", description: "Bakes a fresh batch every few seconds.", icon: .emoji("🧑‍🍳"), baseCost: 100, baseOutput: 1),
        GeneratorDef(id: "gen.oven", name: "Stone Oven", description: "Hot, steady and reliable.", icon: .emoji("🔥"), baseCost: 1_100, baseOutput: 8),
        GeneratorDef(id: "gen.bakery", name: "Bakery", description: "A whole shop dedicated to the cause.", icon: .emoji("🏪"), baseCost: 12_000, baseOutput: 47),
        GeneratorDef(id: "gen.factory", name: "Factory", description: "Mass production, mass delight.", icon: .emoji("🏭"), baseCost: 130_000, baseOutput: 260),
        GeneratorDef(id: "gen.fleet", name: "Delivery Fleet", description: "Brings in supplies from everywhere.", icon: .emoji("🚚"), baseCost: 1_400_000, baseOutput: 1_400),
        GeneratorDef(id: "gen.rocket", name: "Rocket Kitchen", description: "Baking in low orbit.", icon: .emoji("🚀"), baseCost: 20_000_000, baseOutput: 7_800),
        GeneratorDef(id: "gen.portal", name: "Dough Portal", description: "Pulls dough from other dimensions.", icon: .emoji("🌀"), baseCost: 330_000_000, baseOutput: 44_000),
        GeneratorDef(id: "gen.time", name: "Time Oven", description: "Bakes yesterday's batches again.", icon: .emoji("⏳"), baseCost: 5_100_000_000, baseOutput: 260_000),
        GeneratorDef(id: "gen.galaxy", name: "Galaxy Bakery", description: "A spiral arm full of ovens.", icon: .emoji("🌌"), baseCost: 75_000_000_000, baseOutput: 1_600_000)
    ]

    static let upgrades: [UpgradeDef] = {
        var list: [UpgradeDef] = [
            UpgradeDef(id: "up.click1", name: "Strong Taps", description: "Clicks are twice as strong.", icon: .emoji("💪"), cost: 100, kind: .clickMultiplier, value: 2),
            UpgradeDef(id: "up.click2", name: "Golden Fingers", description: "Clicks are twice as strong.", icon: .emoji("✋"), cost: 600, kind: .clickMultiplier, value: 2, requiredCount: 5),
            UpgradeDef(id: "up.click3", name: "Power Gloves", description: "Clicks are twice as strong.", icon: .emoji("🥊"), cost: 12_000, kind: .clickMultiplier, value: 2, requiredCount: 25),
            UpgradeDef(id: "up.cps1", name: "Sharing Is Caring", description: "Clicks gain 1% of your per second.", icon: .emoji("🤝"), cost: 50_000, kind: .cpsToClick, value: 1, requiredCount: 40),
            UpgradeDef(id: "up.cps2", name: "Synergy", description: "Clicks gain another 2% of your per second.", icon: .emoji("🔗"), cost: 5_000_000, kind: .cpsToClick, value: 2, requiredCount: 100),
            UpgradeDef(id: "up.crit1", name: "Lucky Charm", description: "+5% critical click chance.", icon: .emoji("🍀"), cost: 7_500, kind: .critChance, value: 5, requiredCount: 15),
            UpgradeDef(id: "up.global1", name: "Secret Recipe", description: "All production +10%.", icon: .emoji("📜"), cost: 250_000, kind: .globalMultiplier, value: 1.1, requiredCount: 50),
            UpgradeDef(id: "up.global2", name: "Family Cookbook", description: "All production +25%.", icon: .emoji("📖"), cost: 25_000_000, kind: .globalMultiplier, value: 1.25, requiredCount: 120)
        ]
        let tiers: [(Int, Double, String)] = [(1, 10, "Polished"), (10, 50, "Supercharged"), (25, 500, "Legendary")]
        for g in generators {
            for (count, mult, prefix) in tiers {
                list.append(UpgradeDef(
                    id: "up.\(g.id).\(count)",
                    name: "\(prefix) \(g.name)",
                    description: "\(g.name) output is doubled.",
                    icon: g.icon,
                    cost: g.baseCost * mult,
                    kind: .generatorMultiplier,
                    value: 2,
                    targetID: g.id,
                    requiredCount: count
                ))
            }
        }
        return list
    }()

    static let achievements: [AchievementDef] = [
        AchievementDef(id: "ach.e1", name: "First Bite", description: "Earn your first one.", icon: .emoji("🍪"), kind: .earned, threshold: 1),
        AchievementDef(id: "ach.e2", name: "Snack Stash", description: "Earn 1,000.", icon: .emoji("🥡"), kind: .earned, threshold: 1_000),
        AchievementDef(id: "ach.e3", name: "Pantry Full", description: "Earn 100K.", icon: .emoji("🏺"), kind: .earned, threshold: 100_000),
        AchievementDef(id: "ach.e4", name: "Millionaire", description: "Earn 1M.", icon: .emoji("💰"), kind: .earned, threshold: 1_000_000),
        AchievementDef(id: "ach.e5", name: "Billionaire", description: "Earn 1B.", icon: .emoji("🏦"), kind: .earned, threshold: 1_000_000_000),
        AchievementDef(id: "ach.e6", name: "Trillionaire", description: "Earn 1T.", icon: .emoji("👑"), kind: .earned, threshold: 1_000_000_000_000, rewardPercent: 2),
        AchievementDef(id: "ach.c1", name: "Warming Up", description: "Click 100 times.", icon: .emoji("👆"), kind: .clicks, threshold: 100),
        AchievementDef(id: "ach.c2", name: "Tap Dancer", description: "Click 1,000 times.", icon: .emoji("💃"), kind: .clicks, threshold: 1_000),
        AchievementDef(id: "ach.c3", name: "Unstoppable", description: "Click 10,000 times.", icon: .emoji("⚡️"), kind: .clicks, threshold: 10_000, rewardPercent: 2),
        AchievementDef(id: "ach.g1", name: "Getting Help", description: "Own 10 generators.", icon: .emoji("🧰"), kind: .generators, threshold: 10),
        AchievementDef(id: "ach.g2", name: "Small Business", description: "Own 50 generators.", icon: .emoji("🏢"), kind: .generators, threshold: 50),
        AchievementDef(id: "ach.g3", name: "Empire", description: "Own 200 generators.", icon: .emoji("🏰"), kind: .generators, threshold: 200, rewardPercent: 3),
        AchievementDef(id: "ach.s1", name: "Steady Flow", description: "Reach 10 per second.", icon: .emoji("🚰"), kind: .cps, threshold: 10),
        AchievementDef(id: "ach.s2", name: "Rushing River", description: "Reach 1,000 per second.", icon: .emoji("🌊"), kind: .cps, threshold: 1_000),
        AchievementDef(id: "ach.s3", name: "Torrent", description: "Reach 1M per second.", icon: .emoji("🌪️"), kind: .cps, threshold: 1_000_000, rewardPercent: 3),
        AchievementDef(id: "ach.b1", name: "Shiny!", description: "Catch a bonus.", icon: .emoji("🌟"), kind: .bonuses, threshold: 1),
        AchievementDef(id: "ach.b2", name: "Star Catcher", description: "Catch 25 bonuses.", icon: .emoji("🌠"), kind: .bonuses, threshold: 25, rewardPercent: 2),
        AchievementDef(id: "ach.u1", name: "Tinkerer", description: "Buy 10 upgrades.", icon: .emoji("🔧"), kind: .upgrades, threshold: 10)
    ]
}

struct Preset: Identifiable {
    let id: String
    let name: String
    let icon: String
    let colors: [RGBA]
    let apply: (inout GameConfig) -> Void

    static let all: [Preset] = [
        Preset(id: "bakery", name: "Warm Bakery", icon: "🍪", colors: [RGBA(0.42, 0.24, 0.13), RGBA(0.78, 0.46, 0.2)]) { c in
            let fresh = GameConfig()
            c.theme = fresh.theme
            c.background = fresh.background
            c.clicker.asset = .emoji("🍪")
            c.currencyName = "Cookies"
            c.currencyIcon = "🍪"
            c.effects.particleEmojis = "🍪"
            c.bonus.asset = .emoji("🌟")
        },
        Preset(id: "neon", name: "Neon Night", icon: "💎", colors: [RGBA(0.25, 0.05, 0.4), RGBA(1, 0.2, 0.7)]) { c in
            c.theme.appearance = .dark
            c.theme.accent = RGBA(1, 0.25, 0.75)
            c.theme.glassVariant = .clear
            c.theme.glassTinted = true
            c.theme.glassTint = RGBA(0.6, 0.2, 1)
            c.theme.fontDesign = .mono
            c.background.style = .mesh
            c.background.color1 = RGBA(0.25, 0.05, 0.4)
            c.background.color2 = RGBA(0.03, 0.02, 0.1)
            c.background.color3 = RGBA(1, 0.2, 0.7)
            c.background.rayColor = RGBA(1, 0.3, 0.9, 0.18)
            c.clicker.asset = .symbol("diamond.fill", RGBA(1, 0.35, 0.85))
            c.clicker.glowColor = RGBA(1, 0.2, 0.8, 0.9)
            c.currencyName = "Gems"
            c.currencyIcon = "💎"
            c.effects.particleEmojis = "💎✨"
            c.effects.floatingColor = RGBA(0.6, 1, 1)
            c.bonus.asset = .emoji("🔮")
        },
        Preset(id: "ocean", name: "Deep Ocean", icon: "🐚", colors: [RGBA(0.02, 0.2, 0.4), RGBA(0.1, 0.7, 0.8)]) { c in
            c.theme.appearance = .dark
            c.theme.accent = RGBA(0.3, 0.85, 0.95)
            c.theme.glassVariant = .regular
            c.theme.glassTinted = false
            c.theme.fontDesign = .rounded
            c.background.style = .mesh
            c.background.color1 = RGBA(0.02, 0.25, 0.45)
            c.background.color2 = RGBA(0.01, 0.06, 0.15)
            c.background.color3 = RGBA(0.1, 0.7, 0.8)
            c.background.rayColor = RGBA(0.7, 1, 1, 0.12)
            c.clicker.asset = .emoji("🐚")
            c.clicker.glowColor = RGBA(0.4, 0.9, 1, 0.7)
            c.currencyName = "Pearls"
            c.currencyIcon = "🫧"
            c.effects.particleEmojis = "🫧🐠"
            c.effects.floatingColor = RGBA(0.85, 1, 1)
            c.bonus.asset = .emoji("🐙")
        },
        Preset(id: "candy", name: "Candy Pop", icon: "🍭", colors: [RGBA(1, 0.8, 0.9), RGBA(0.7, 0.85, 1)]) { c in
            c.theme.appearance = .light
            c.theme.accent = RGBA(1, 0.35, 0.6)
            c.theme.textColor = RGBA(0.35, 0.1, 0.25)
            c.theme.secondaryText = RGBA(0.35, 0.1, 0.25, 0.65)
            c.theme.glassVariant = .regular
            c.theme.glassTinted = true
            c.theme.glassTint = RGBA(1, 0.6, 0.8)
            c.theme.fontDesign = .rounded
            c.background.style = .mesh
            c.background.color1 = RGBA(1, 0.82, 0.9)
            c.background.color2 = RGBA(0.75, 0.85, 1)
            c.background.color3 = RGBA(1, 0.95, 0.7)
            c.background.vignette = false
            c.background.rayColor = RGBA(1, 1, 1, 0.35)
            c.clicker.asset = .emoji("🍭")
            c.clicker.glowColor = RGBA(1, 0.5, 0.8, 0.7)
            c.currencyName = "Sweets"
            c.currencyIcon = "🍬"
            c.effects.particleEmojis = "🍬🍭🧁"
            c.effects.floatingColor = RGBA(1, 0.3, 0.6)
            c.bonus.asset = .emoji("🦄")
        },
        Preset(id: "space", name: "Deep Space", icon: "🪐", colors: [RGBA(0.02, 0.02, 0.08), RGBA(0.3, 0.2, 0.7)]) { c in
            c.theme.appearance = .dark
            c.theme.accent = RGBA(0.6, 0.55, 1)
            c.theme.textColor = RGBA(1, 1, 1)
            c.theme.secondaryText = RGBA(1, 1, 1, 0.6)
            c.theme.glassVariant = .clear
            c.theme.glassTinted = false
            c.theme.fontDesign = .standard
            c.background.style = .gradient
            c.background.radial = true
            c.background.color1 = RGBA(0.18, 0.12, 0.4)
            c.background.color2 = RGBA(0.01, 0.01, 0.04)
            c.background.rain = true
            c.background.rainUseCurrencyIcon = false
            c.background.rainEmoji = "✦"
            c.background.rayColor = RGBA(0.7, 0.7, 1, 0.1)
            c.clicker.asset = .emoji("🪐")
            c.clicker.spin = true
            c.clicker.glowColor = RGBA(0.6, 0.5, 1, 0.8)
            c.currencyName = "Stardust"
            c.currencyIcon = "✨"
            c.effects.particleEmojis = "⭐️✨"
            c.bonus.asset = .emoji("☄️")
        },
        Preset(id: "forest", name: "Forest", icon: "🌳", colors: [RGBA(0.1, 0.3, 0.15), RGBA(0.5, 0.75, 0.3)]) { c in
            c.theme.appearance = .dark
            c.theme.accent = RGBA(0.55, 0.9, 0.4)
            c.theme.textColor = RGBA(0.96, 1, 0.92)
            c.theme.secondaryText = RGBA(0.96, 1, 0.92, 0.7)
            c.theme.glassVariant = .regular
            c.theme.glassTinted = true
            c.theme.glassTint = RGBA(0.3, 0.6, 0.3)
            c.theme.fontDesign = .serif
            c.background.style = .mesh
            c.background.color1 = RGBA(0.12, 0.32, 0.16)
            c.background.color2 = RGBA(0.03, 0.1, 0.05)
            c.background.color3 = RGBA(0.5, 0.75, 0.3)
            c.background.rayColor = RGBA(1, 1, 0.7, 0.12)
            c.clicker.asset = .emoji("🌳")
            c.clicker.glowColor = RGBA(0.6, 1, 0.4, 0.6)
            c.currencyName = "Leaves"
            c.currencyIcon = "🍃"
            c.effects.particleEmojis = "🍃🍂"
            c.bonus.asset = .emoji("🦋")
        },
        Preset(id: "minimal", name: "Minimal", icon: "⚪️", colors: [RGBA(0.95, 0.95, 0.96), RGBA(0.8, 0.8, 0.82)]) { c in
            c.theme.appearance = .light
            c.theme.accent = RGBA(0.1, 0.45, 1)
            c.theme.textColor = RGBA(0.08, 0.08, 0.1)
            c.theme.secondaryText = RGBA(0.08, 0.08, 0.1, 0.55)
            c.theme.glassVariant = .regular
            c.theme.glassTinted = false
            c.theme.fontDesign = .standard
            c.theme.fontWeight = .semibold
            c.background.style = .solid
            c.background.color1 = RGBA(0.94, 0.94, 0.96)
            c.background.rays = false
            c.background.rain = false
            c.background.vignette = false
            c.clicker.asset = .symbol("circle.fill", RGBA(0.1, 0.45, 1))
            c.clicker.size = 180
            c.clicker.glow = false
            c.clicker.glassPlate = true
            c.currencyName = "Points"
            c.currencyIcon = "●"
            c.effects.particles = false
            c.effects.floatingColor = RGBA(0.1, 0.45, 1)
            c.bonus.asset = .symbol("sparkle", RGBA(1, 0.7, 0))
        }
    ]
}
