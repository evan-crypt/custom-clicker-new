import Foundation

struct GameState: Codable, Equatable {
    var currency: Double = 0
    var totalEarned: Double = 0
    var allTimeEarned: Double = 0
    var handmade: Double = 0
    var clicks: Int = 0
    var allTimeClicks: Int = 0
    var owned: [String: Int] = [:]
    var upgrades: Set<String> = []
    var achievements: Set<String> = []
    var bonusesClicked: Int = 0
    var prestigePoints: Double = 0
    var prestigeCount: Int = 0
    var highestCPS: Double = 0
    var playTime: Double = 0
    var startDate = Date()
    var lastSave = Date()
}

struct Buff: Identifiable, Equatable {
    let id = UUID()
    var kind: BonusEffect
    var multiplier: Double
    var endsAt: Date
    var duration: Double
}

struct BonusSpawn: Equatable {
    var id = UUID()
    var position: CGPoint
    var spawnedAt: Date
}

struct Toast: Identifiable, Equatable {
    let id = UUID()
    var icon: VisualAsset
    var title: String
    var message: String
}

enum BuyAmount: String, CaseIterable {
    case one, ten, hundred, max
    var label: String {
        switch self {
        case .one: "×1"
        case .ten: "×10"
        case .hundred: "×100"
        case .max: "Max"
        }
    }
    var count: Int {
        switch self {
        case .one: 1
        case .ten: 10
        case .hundred: 100
        case .max: 0
        }
    }
}
