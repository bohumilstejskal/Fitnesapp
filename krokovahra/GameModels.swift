// GameModels.swift

import Foundation
import SwiftUI

// --- SYSTÉM RARIT ---
enum Rarity: String, CaseIterable, Comparable {
    case common = "Běžná"
    case uncommon = "Neobvyklá"
    case rare = "Vzácná"
    case epic = "Epická"
    case legendary = "Legendární"
    
    var color: Color {
        switch self {
        case .common: return .gray
        case .uncommon: return .green
        case .rare: return .blue
        case .epic: return .purple
        case .legendary: return .yellow
        }
    }
    
    private var sortOrder: Int {
        switch self {
        case .common: return 0
        case .uncommon: return 1
        case .rare: return 2
        case .epic: return 3
        case .legendary: return 4
        }
    }
    
    static func < (lhs: Rarity, rhs: Rarity) -> Bool {
        return lhs.sortOrder < rhs.sortOrder
    }
}

// --- SYSTÉM ELEMENTŮ ---
enum Element: String {
    case fire = "Oheň"
    case water = "Voda"
    case air = "Vzduch"
    case earth = "Země"
    case lightning = "Blesk"
    case ice = "Led"
    case light = "Světlo"
    case shadow = "Stín"
    
    var iconName: String {
        switch self {
        case .fire: return "flame.fill"
        case .water: return "drop.fill"
        case .air: return "wind"
        case .earth: return "mountain.2.fill"
        case .lightning: return "bolt.fill"
        case .ice: return "snowflake"
        case .light: return "sun.max.fill"
        case .shadow: return "moon.stars.fill"
        }
    }
}

// --- TYPY MINIHER ---
enum MinigameType {
    case tapFrenzy
    case precisionTaps
    case sliderTiming
    case patternMemory
}

// --- ŠABLONA PRO STICKMANA ---
struct Stickman: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let rarity: Rarity
    let element: Element
    let description: String
    let imageName: String
    let baseHealth: Int
    let baseAttack: Int
    let specialAbilityName: String
    let specialAbilityMinigame: MinigameType
    let specialAbilityCooldown: Int
}

// --- ŠABLONA PRO HRÁČŮV INVENTÁŘ ---
struct PlayerStickman: Identifiable {
    let id: UUID
    let stickman: Stickman // Neměnná data
    
    // Měnitelné stavy
    var cardCount: Int = 0
    var level: Int = 1
    var specialAbilityCooldownTimer: Int = 0
    var currentHP: Int
    
    // Konstruktor
    init(id: UUID = UUID(), stickman: Stickman, cardCount: Int = 0, level: Int = 1) {
        self.id = id
        self.stickman = stickman
        self.cardCount = cardCount
        self.level = level
        // Na začátku jsou životy plné
        self.currentHP = stickman.baseHealth + ((level - 1) * 20)
    }
    
    var totalHealth: Int {
        return stickman.baseHealth + ((level - 1) * 20)
    }
    var currentAttack: Int {
        return stickman.baseAttack + ((level - 1) * 5)
    }
}
// --- ŠABLONY PRO VIZUÁLNÍ EFEKTY V SOUBOJI ---
struct BattleProjectile: Identifiable {
    let id = UUID()
    let imageName: String // Název ikony (např. "bolt.fill")
    let tint: Color      // Barva efektu
    
    var position: CGPoint
    let targetPosition: CGPoint
    let isPlayerProjectile: Bool
    let performance: Double
    let isSpecial: Bool
}

struct HitEffect: Identifiable {
    let id = UUID()
    let imageName: String
    let tint: Color
    
    var position: CGPoint
    var scale: CGFloat = 1.0
    var opacity: Double = 1.0
}
