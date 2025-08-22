// ContentView.swift

import SwiftUI
import HealthKit

// --- Hlavní Pohled Aplikace s Navigační Lištou ---
struct ContentView: View {
    @StateObject private var gameManager = GameManager()
    var body: some View {
        ZStack {
            Color.darkBackground.ignoresSafeArea()
            if gameManager.isHealthKitAuthorized { MainTabView() }
            else { AuthorizationView() }
        }
        .environmentObject(gameManager)
        .onAppear {
            gameManager.requestHealthKitAuthorization()
        }
    }
}

// --- Hlavní Struktura s Navigační Lištou ---
struct MainTabView: View {
    var body: some View {
        TabView {
            UpgradeView().tabItem { Label("Vylepšení", systemImage: "arrow.up.circle.fill") }
            StepsView().tabItem { Label("Kroky", systemImage: "figure.walk.circle.fill") }
            BattleView().tabItem { Label("Boj", systemImage: "bolt.shield.fill") }
        }
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor(Color.darkBackground)
            let itemAppearance = UITabBarItemAppearance()
            itemAppearance.normal.iconColor = .gray
            itemAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.gray]
            itemAppearance.selected.iconColor = .white
            itemAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor.white]
            appearance.stackedLayoutAppearance = itemAppearance
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}

// --- Jednotlivé Obrazovky pro Záložky ---

// 1. OBRAZOVKA: VYLEPŠENÍ
struct UpgradeView: View {
    @EnvironmentObject var gameManager: GameManager
    var body: some View {
        NavigationStack {
            ZStack {
                Color.darkBackground.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 15) {
                        ForEach($gameManager.playerInventory) { $playerStickman in
                            StickmanUpgradeRowView(playerStickman: $playerStickman)
                        }
                    }.padding()
                }.navigationTitle("Vylepšení")
            }.preferredColorScheme(.dark)
        }
    }
}

// 2. OBRAZOVKA: KROKY A BEDNY
struct StepsView: View {
    @EnvironmentObject var gameManager: GameManager
    var body: some View {
        NavigationStack {
            ZStack {
                Color.darkBackground.ignoresSafeArea()
                VStack(spacing: 30) {
                    HeaderView()
                    Button(action: { withAnimation { gameManager.openCrate() } }) {
                        Text("Otevřít bednu (1000 kroků)")
                    }
                    .buttonStyle(PrimaryButtonStyle(color: .purple))
                    .disabled(gameManager.steps < 1000)
                    if let lastLoot = gameManager.lastLootMessage {
                        Text(lastLoot).font(.headline).foregroundColor(.yellow).padding().multilineTextAlignment(.center).transition(.scale.animation(.spring()))
                    }
                    Spacer()
                }.padding().navigationTitle("Kroky a Odměny")
            }.preferredColorScheme(.dark)
        }
    }
}

// 3. OBRAZOVKA: SOUBOJ
struct BattleView: View {
    @EnvironmentObject var gameManager: GameManager
    @State private var showMinigame = false
    @State private var minigamePerformance: Double = 0
    @State private var activeMinigame: MinigameType? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color.darkBackground.ignoresSafeArea()
                
                // --- VRSTVA PRO ANIMACE ---
                Group {
                    ForEach(gameManager.hitEffects) { effect in
                        Image(systemName: effect.imageName)
                            .font(.system(size: 80))
                            .foregroundColor(effect.tint)
                            .scaleEffect(effect.scale)
                            .opacity(effect.opacity)
                            .position(effect.position)
                    }
                    
                    ForEach(gameManager.activeProjectiles) { projectile in
                        Image(systemName: projectile.imageName)
                            .font(.largeTitle)
                            .foregroundColor(projectile.tint)
                            .shadow(color: projectile.tint, radius: 10)
                            .position(projectile.position)
                    }
                }
                .animation(.linear(duration: 1.0/60.0), value: gameManager.activeProjectiles.map { $0.position })
                .animation(.easeOut(duration: 0.5), value: gameManager.hitEffects.map { $0.scale })
                
                
                // --- VRSTVA PRO UI ---
                VStack(spacing: 20) {
                    if let battle = gameManager.currentBattle {
                        HStack {
                            BattleCharacterView(character: battle.player, isPlayer: true)
                            Spacer()
                            BattleCharacterView(character: battle.enemy, isPlayer: false)
                        }
                        
                        ScrollViewReader { scrollView in
                            ScrollView {
                                Text(gameManager.battleLog).font(.system(.body, design: .monospaced)).foregroundColor(.white).frame(maxWidth: .infinity, alignment: .leading)
                                    .id("bottom")
                            }
                            .onChange(of: gameManager.battleLog) {
                                withAnimation { scrollView.scrollTo("bottom", anchor: .bottom) }
                            }
                        }
                        .frame(height: 100)
                        .padding().background(Color.black.opacity(0.2)).cornerRadius(15)
                        
                        if battle.isPlayerTurn {
                            VStack {
                                Button("Běžný Útok") { gameManager.performPlayerAttack() }
                                    .buttonStyle(PrimaryButtonStyle(color: .red))
                                
                                Button("\(battle.player.stickman.specialAbilityName) (\(battle.player.specialAbilityCooldownTimer))") {
                                    self.activeMinigame = battle.player.stickman.specialAbilityMinigame
                                    self.showMinigame = true
                                }
                                .buttonStyle(PrimaryButtonStyle(color: .cyan))
                                .disabled(battle.player.specialAbilityCooldownTimer > 0)
                            }
                        } else {
                             Text("Čeká se na tah nepřítele...").foregroundColor(.gray).transition(.opacity)
                        }
                        
                    } else {
                        Spacer()
                        Text("Vyzvi náhodného protivníka!").font(.title).fontWeight(.bold).foregroundColor(.white).multilineTextAlignment(.center)
                        Button("Najít Souboj!") { gameManager.startNewBattle() }
                            .buttonStyle(PrimaryButtonStyle(color: .red))
                        Spacer()
                    }
                }
                .padding()
            }
            .navigationTitle("Aréna")
            .overlay(
                Group {
                    if showMinigame, let minigameType = activeMinigame {
                        switch minigameType {
                        case .tapFrenzy:
                            TapFrenzyMinigameView(performance: $minigamePerformance, isActive: $showMinigame)
                        case .precisionTaps:
                            PrecisionTapsMinigameView(performance: $minigamePerformance, isActive: $showMinigame)
                        case .sliderTiming:
                            SliderTimingMinigameView(performance: $minigamePerformance, isActive: $showMinigame)
                        case .patternMemory:
                            PatternMemoryMinigameView(performance: $minigamePerformance, isActive: $showMinigame)
                        }
                    }
                }
            )
            .onChange(of: showMinigame) {
                if !showMinigame && activeMinigame != nil {
                    gameManager.performPlayerSpecialAttack(performance: minigamePerformance)
                    activeMinigame = nil
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}


// --- Dílčí Komponenty ---

struct HeaderView: View {
    @EnvironmentObject var gameManager: GameManager
    var body: some View {
        VStack {
            HStack {
                VStack(alignment: .leading) {
                    Text("\(gameManager.steps) kroků").font(.title).fontWeight(.bold).foregroundColor(.white)
                    Text("Celkem na účtě").foregroundColor(.gray)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("💰 \(gameManager.gold) Zlaťáků").fontWeight(.semibold).foregroundColor(.yellow)
                    Text("💎 \(gameManager.specialCurrency) Krystalů").fontWeight(.semibold).foregroundColor(.cyan)
                }
            }
            VStack(alignment: .leading, spacing: 5) {
                 Text("Úroveň \(gameManager.playerLevel)").font(.headline).fontWeight(.bold).foregroundColor(.white)
                ProgressView(value: Double(gameManager.playerXP), total: Double(gameManager.xpForNextLevel)).tint(.green)
                Text("XP: \(gameManager.playerXP) / \(gameManager.xpForNextLevel)").font(.caption).foregroundColor(.gray)
            }
            .padding(.top, 10)
        }
        .padding()
        .background(Color.black.opacity(0.2))
        .cornerRadius(15)
    }
}

struct StickmanUpgradeRowView: View {
    @EnvironmentObject var gameManager: GameManager
    @Binding var playerStickman: PlayerStickman
    @State private var isAnimatingUpgrade = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    Circle()
                        .fill(playerStickman.stickman.rarity.color.opacity(0.2))
                        .frame(width: 60, height: 60)
                    Image(systemName: playerStickman.stickman.imageName)
                        .font(.system(size: 30))
                        .foregroundColor(playerStickman.stickman.rarity.color)
                        .scaleEffect(isAnimatingUpgrade ? 1.5 : 1.0)
                        .rotationEffect(.degrees(isAnimatingUpgrade ? 360 : 0))
                }
                VStack(alignment: .leading) {
                    Text(playerStickman.stickman.name).font(.title2).fontWeight(.bold).foregroundColor(playerStickman.stickman.rarity.color)
                    HStack {
                        Text(playerStickman.stickman.rarity.rawValue)
                        Image(systemName: playerStickman.stickman.element.iconName)
                        Text(playerStickman.stickman.element.rawValue)
                    }
                    .font(.subheadline).foregroundColor(.gray)
                }
                Spacer()
            }
            HStack {
                Label("Životy: \(playerStickman.totalHealth)", systemImage: "heart.fill").foregroundColor(.green)
                Spacer()
                Label("Útok: \(playerStickman.currentAttack)", systemImage: "bolt.horizontal.fill").foregroundColor(.red)
            }.font(.subheadline).fontWeight(.medium)
            VStack(alignment: .leading) {
                Text("Úroveň \(playerStickman.level)").font(.headline)
                ProgressView(value: Double(playerStickman.cardCount), total: Double(cardsNeededForNextLevel()))
                    .tint(playerStickman.stickman.rarity.color)
                Text("Karty: \(playerStickman.cardCount) / \(cardsNeededForNextLevel())").font(.caption).foregroundColor(.gray)
            }
            Button(action: {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.4)) {
                    isAnimatingUpgrade = true
                    gameManager.upgradeStickman(playerStickman.id)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    withAnimation { isAnimatingUpgrade = false }
                }
            }) {
                Text("Vylepšit za \(goldNeededForNextLevel())💰")
            }
            .buttonStyle(PrimaryButtonStyle(color: canUpgrade() ? .green : .gray))
            .disabled(!canUpgrade())
        }
        .padding()
        .background(Color.black.opacity(0.2))
        .cornerRadius(15)
    }
    
    func cardsNeededForNextLevel() -> Int { gameManager.cardsNeeded(for: playerStickman) }
    func goldNeededForNextLevel() -> Int { gameManager.goldNeeded(for: playerStickman) }
    func canUpgrade() -> Bool { gameManager.canUpgrade(playerStickman) }
}

struct BattleCharacterView: View {
    let character: PlayerStickman
    let isPlayer: Bool
    
    var body: some View {
        VStack {
            Text(character.stickman.name)
                .font(.headline)
                .foregroundColor(isPlayer ? .white : .red)
            Image(systemName: character.stickman.imageName)
                .font(.system(size: 80))
                .foregroundColor(character.stickman.rarity.color)
            ProgressView(value: Double(character.currentHP), total: Double(character.totalHealth))
                .tint(isPlayer ? .green : .red)
                .scaleEffect(x: 1, y: 4, anchor: .center)
            Text("HP: \(character.currentHP)")
                .font(.caption)
                .foregroundColor(.white)
        }
        .padding()
        .background(Color.black.opacity(0.2))
        .cornerRadius(15)
    }
}


// --- KNIHOVNA MINIHER ---
struct TapFrenzyMinigameView: View {
    let targetTaps: Int = 20
    let timeLimit: Double = 5.0
    @Binding var performance: Double
    @Binding var isActive: Bool
    @State private var tapCount = 0
    @State private var timeRemaining: Double
    let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    init(performance: Binding<Double>, isActive: Binding<Bool>) {
        self._performance = performance
        self._isActive = isActive
        self._timeRemaining = State(initialValue: timeLimit)
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
            VStack(spacing: 20) {
                Text("RYCHLE ŤUKEJ!").font(.largeTitle).fontWeight(.bold).foregroundColor(.yellow)
                Text("\(tapCount) / \(targetTaps)").font(.system(size: 60, weight: .bold, design: .rounded)).foregroundColor(.white)
                ProgressView(value: timeRemaining, total: timeLimit).tint(.red).scaleEffect(x: 1, y: 2, anchor: .center)
                Rectangle().fill(Color.white.opacity(0.01)).onTapGesture {
                    if timeRemaining > 0 {
                        tapCount += 1
                        if tapCount >= targetTaps { completeMinigame() }
                    }
                }
            }
            .padding(40)
        }
        .onReceive(timer) { _ in
            guard isActive else { return }
            if timeRemaining > 0 { timeRemaining -= 0.1 } else { completeMinigame() }
        }
    }
    
    func completeMinigame() {
        performance = min(1.0, Double(tapCount) / Double(targetTaps))
        timer.upstream.connect().cancel()
        isActive = false
    }
}

struct PrecisionTapsMinigameView: View {
    let targetCount = 5
    @Binding var performance: Double
    @Binding var isActive: Bool
    @State private var targets: [Target] = []
    @State private var taps = 0
    
    struct Target: Identifiable {
        let id = UUID()
        let position: CGPoint
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
            VStack {
                 Text("Zasáhni všechny terče!").font(.largeTitle).fontWeight(.bold).foregroundColor(.cyan).padding()
            }.frame(maxHeight: .infinity, alignment: .top)
            ForEach(targets) { target in
                Circle().fill(Color.cyan).frame(width: 60, height: 60)
                    .overlay(Circle().stroke(Color.white, lineWidth: 3))
                    .position(target.position)
                    .onTapGesture {
                        taps += 1
                        targets.removeAll { $0.id == target.id }
                        if targets.isEmpty { completeMinigame() }
                    }
            }
        }
        .onAppear {
            generateTargets()
        }
    }
    
    func generateTargets() {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let safeArea = windowScene.windows.first?.safeAreaInsets else { return }
        let screenWidth = UIScreen.main.bounds.width - safeArea.left - safeArea.right
        let screenHeight = UIScreen.main.bounds.height - safeArea.top - safeArea.bottom
        for _ in 0..<targetCount {
            let randomX = CGFloat.random(in: 50...(screenWidth - 50))
            let randomY = CGFloat.random(in: 150...(screenHeight - 100))
            targets.append(Target(position: CGPoint(x: randomX, y: randomY)))
        }
    }
    
    func completeMinigame() {
        performance = Double(taps) / Double(targetCount)
        isActive = false
    }
}

struct SliderTimingMinigameView: View {
    @Binding var performance: Double
    @Binding var isActive: Bool
    @State private var sliderValue: Double = 0.0
    let targetZone = 0.7...0.8
    let timer = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
            VStack(spacing: 30) {
                Text("Zastav posuvník v zóně!").font(.largeTitle).fontWeight(.bold).foregroundColor(.green)
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.gray.opacity(0.5))
                        Rectangle().fill(Color.green).frame(width: geometry.size.width * (targetZone.upperBound - targetZone.lowerBound))
                            .offset(x: geometry.size.width * targetZone.lowerBound)
                        Rectangle().fill(Color.white).frame(width: 10)
                            .offset(x: geometry.size.width * sliderValue)
                    }
                }
                .frame(height: 40).cornerRadius(20)
                Button("STOP") { completeMinigame() }.buttonStyle(PrimaryButtonStyle(color: .green))
            }
            .padding(40)
        }
        .onReceive(timer) { _ in
            guard isActive else { return }
            sliderValue += 0.015
            if sliderValue > 1.0 { sliderValue = 0 }
        }
    }
    
    func completeMinigame() {
        let midPoint = (targetZone.upperBound + targetZone.lowerBound) / 2
        let distance = abs(sliderValue - midPoint)
        performance = max(0, 1.0 - (distance / 0.5))
        timer.upstream.connect().cancel()
        isActive = false
    }
}

struct PatternMemoryMinigameView: View {
    let patternLength = 4
    @Binding var performance: Double
    @Binding var isActive: Bool
    @State private var pattern: [Int] = []
    @State private var playerInput: [Int] = []
    @State private var highlightedButton: Int?
    @State private var isShowingPattern = true
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
            VStack(spacing: 20) {
                Text(isShowingPattern ? "Zapamatuj si sekvenci..." : "Zopakuj sekvenci!").font(.largeTitle).fontWeight(.bold).foregroundColor(.orange)
                Grid(horizontalSpacing: 20, verticalSpacing: 20) {
                    GridRow { button(for: 1); button(for: 2); button(for: 3) }
                    GridRow { button(for: 4); button(for: 5); button(for: 6) }
                    GridRow { button(for: 7); button(for: 8); button(for: 9) }
                }
            }
            .padding(40)
        }
        .onAppear {
            generateAndShowPattern()
        }
    }
    
    func button(for index: Int) -> some View {
        Button(action: { playerTapped(index) }) {
            Rectangle().fill(highlightedButton == index ? Color.orange : Color.gray).aspectRatio(1, contentMode: .fit).cornerRadius(10)
        }.disabled(isShowingPattern)
    }
    
    func playerTapped(_ index: Int) {
        playerInput.append(index)
        if pattern[playerInput.count - 1] != index { completeMinigame(success: false); return }
        if playerInput.count == patternLength { completeMinigame(success: true) }
    }

    func generateAndShowPattern() {
        for _ in 0..<patternLength { pattern.append(Int.random(in: 1...9)) }
        for i in 0..<pattern.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.8) {
                highlightedButton = pattern[i]
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    highlightedButton = nil
                    if i == pattern.count - 1 { isShowingPattern = false }
                }
            }
        }
    }
    
    func completeMinigame(success: Bool) {
        performance = success ? 1.0 : 0.0
        isActive = false
    }
}


// --- Zbytek souboru ---
extension Color {
    static let darkBackground = Color(red: 0.1, green: 0.1, blue: 0.12)
}

struct AuthorizationView: View {
    @EnvironmentObject var gameManager: GameManager
    var body: some View {
        VStack(spacing: 20) {
            Text("Vítejte!").font(.largeTitle).fontWeight(.bold).foregroundColor(.white)
            Text("Povolte prosím přístup ke Zdraví...").multilineTextAlignment(.center).foregroundColor(.gray)
            Button("Povolit přístup", action: gameManager.requestHealthKitAuthorization).buttonStyle(PrimaryButtonStyle())
        }
        .padding(30)
    }
}

// Tato definice musí být v Helpers.swift, ale pro kompletnost ji dávám i sem s poznámkou
// Pokud máte Helpers.swift, smažte tuto definici odsud
// struct PrimaryButtonStyle: ButtonStyle { ... }

@MainActor
class GameManager: ObservableObject {
    let allStickmen: [Stickman] = [
        Stickman(name: "Ohnivý Skřítek", rarity: .common, element: .fire, description: "Malý, ale zápalný.", imageName: "figure.walk", baseHealth: 90, baseAttack: 12, specialAbilityName: "Ohnivá koule", specialAbilityMinigame: .tapFrenzy, specialAbilityCooldown: 3),
        Stickman(name: "Kamenný Golem", rarity: .common, element: .earth, description: "Pomalý, ale odolný.", imageName: "figure.wrestling", baseHealth: 120, baseAttack: 8, specialAbilityName: "Zpevnit", specialAbilityMinigame: .sliderTiming, specialAbilityCooldown: 4),
        Stickman(name: "Vodní Žínka", rarity: .common, element: .water, description: "Léčí své spojence.", imageName: "figure.stand", baseHealth: 100, baseAttack: 5, specialAbilityName: "Uzdravení", specialAbilityMinigame: .tapFrenzy, specialAbilityCooldown: 4),
        Stickman(name: "Vzdušný Vílík", rarity: .common, element: .air, description: "Rychle se pohybuje.", imageName: "figure.run", baseHealth: 80, baseAttack: 11, specialAbilityName: "Zrychlení", specialAbilityMinigame: .precisionTaps, specialAbilityCooldown: 3),
        Stickman(name: "Bleskový Titán", rarity: .epic, element: .lightning, description: "Ovládá sílu bouře.", imageName: "bolt.circle.fill", baseHealth: 300, baseAttack: 45, specialAbilityName: "Řetězový blesk", specialAbilityMinigame: .patternMemory, specialAbilityCooldown: 5),
        Stickman(name: "Ledová Královna", rarity: .epic, element: .ice, description: "Zmrazí nepřátele na kost.", imageName: "snowflake.circle.fill", baseHealth: 280, baseAttack: 40, specialAbilityName: "Mrazivý Dech", specialAbilityMinigame: .sliderTiming, specialAbilityCooldown: 4)
    ]
    
    @Published var gold: Int = 500
    @Published var specialCurrency: Int = 50
    @Published var steps: Int = 0
    @Published var playerInventory: [PlayerStickman] = []
    @Published var isHealthKitAuthorized = false
    @Published var lastLootMessage: String?
    @Published var playerLevel: Int = 1
    @Published var playerXP: Int = 0
    let xpForNextLevel: Int = 10000
    private var healthStore = HKHealthStore()
    
    @Published var currentBattle: BattleState?
    @Published var battleLog: String = ""
    @Published var activeProjectiles: [BattleProjectile] = []
    @Published var hitEffects: [HitEffect] = []
    private var gameTimer: Timer?

    class BattleState {
        @Published var player: PlayerStickman
        @Published var enemy: PlayerStickman
        @Published var isPlayerTurn: Bool = true
        
        init(player: PlayerStickman, enemy: PlayerStickman) {
            self.player = player
            self.enemy = enemy
        }
    }

    init() {
        playerInventory = allStickmen.map { stickman in
            PlayerStickman(stickman: stickman)
        }
    }
    
    func cardsNeeded(for stickman: PlayerStickman) -> Int { stickman.level * 10 }
    func goldNeeded(for stickman: PlayerStickman) -> Int { stickman.level * 100 }
    func canUpgrade(_ stickman: PlayerStickman) -> Bool {
        return stickman.cardCount >= cardsNeeded(for: stickman) && gold >= goldNeeded(for: stickman)
    }
    
    func upgradeStickman(_ id: UUID) {
        guard let index = playerInventory.firstIndex(where: { $0.id == id }) else { return }
        guard canUpgrade(playerInventory[index]) else { return }
        
        gold -= goldNeeded(for: playerInventory[index])
        playerInventory[index].cardCount -= cardsNeeded(for: playerInventory[index])
        playerInventory[index].level += 1
    }

    func startNewBattle() {
        guard let playerFighter = playerInventory.filter({$0.cardCount > 0 || $0.level > 1}).randomElement() else {
            battleLog = "Nemáš žádné bojovníky!"
            return
        }
        let enemyStickman = allStickmen.randomElement()!
        let enemyLevel = max(1, playerFighter.level + Int.random(in: -1...1))
        
        var playerWithFreshState = playerFighter
        playerWithFreshState.currentHP = playerWithFreshState.totalHealth
        playerWithFreshState.specialAbilityCooldownTimer = 0
        
        var enemy = PlayerStickman(stickman: enemyStickman, level: enemyLevel)
        enemy.currentHP = enemy.totalHealth
        
        self.currentBattle = BattleState(player: playerWithFreshState, enemy: enemy)
        self.battleLog = "Souboj začíná!\n"
        startGameloop()
    }
    
    func endBattle() {
        gameTimer?.invalidate()
        gameTimer = nil
        activeProjectiles.removeAll()
        hitEffects.removeAll()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            self.currentBattle = nil
        }
    }

    func performPlayerAttack() {
        guard let battle = currentBattle, battle.isPlayerTurn else { return }
        battleLog += "💥 Použil jsi běžný útok!\n"
        createProjectile(from: .player, to: .enemy, color: .red)
        endPlayerTurn()
    }

    func performPlayerSpecialAttack(performance: Double) {
        guard let battle = currentBattle, battle.isPlayerTurn else { return }
        battleLog += "✨ Použil jsi \(battle.player.stickman.specialAbilityName)!\n"
        createProjectile(from: .player, to: .enemy, color: .cyan, isSpecial: true, performance: performance)
        battle.player.specialAbilityCooldownTimer = battle.player.stickman.specialAbilityCooldown
        endPlayerTurn()
    }
    
    func performEnemyTurn() {
        guard let battle = currentBattle, !battle.isPlayerTurn else { return }
        battleLog += "🩸 Nepřítel útočí!\n"
        createProjectile(from: .enemy, to: .player, color: .orange)
        endEnemyTurn()
    }

    private func endPlayerTurn() {
        guard let battle = currentBattle else { return }
        battle.isPlayerTurn = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.performEnemyTurn()
        }
    }
    
    private func endEnemyTurn() {
        guard let battle = currentBattle else { return }
        battle.player.specialAbilityCooldownTimer = max(0, battle.player.specialAbilityCooldownTimer - 1)
        battle.enemy.specialAbilityCooldownTimer = max(0, battle.enemy.specialAbilityCooldownTimer - 1)
        battle.isPlayerTurn = true
    }
    
    func startGameloop() {
        gameTimer?.invalidate()
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0/60.0, repeats: true) { _ in
            self.updateGameTick()
        }
    }
    
    func updateGameTick() {
        for i in (0..<activeProjectiles.count).reversed() {
            var p = activeProjectiles[i]
            let vectorX = p.targetPosition.x - p.position.x
            let vectorY = p.targetPosition.y - p.position.y
            let distance = sqrt(vectorX * vectorX + vectorY * vectorY)
            
            if distance < 20 {
                handleProjectileImpact(projectile: p)
                activeProjectiles.remove(at: i)
                continue
            }
            activeProjectiles[i].position.x += (vectorX / distance) * 10
            activeProjectiles[i].position.y += (vectorY / distance) * 10
        }
        for i in (0..<hitEffects.count).reversed() {
            hitEffects[i].scale += 0.1
            hitEffects[i].opacity -= 0.04
            if hitEffects[i].opacity <= 0 {
                hitEffects.remove(at: i)
            }
        }
    }
    
    func createProjectile(from source: BattleParticipant, to target: BattleParticipant, color: Color, isSpecial: Bool = false, performance: Double = 1.0) {
        let startPos = source == .player ? CGPoint(x: 100, y: 550) : CGPoint(x: 290, y: 180)
        let endPos = target == .player ? CGPoint(x: 100, y: 550) : CGPoint(x: 290, y: 180)
        
        let projectile = BattleProjectile(
            imageName: isSpecial ? "sparkles" : "bolt.horizontal.fill",
            tint: color,
            position: startPos,
            targetPosition: endPos,
            isPlayerProjectile: source == .player,
            performance: performance,
            isSpecial: isSpecial
        )
        activeProjectiles.append(projectile)
    }
    
    func handleProjectileImpact(projectile: BattleProjectile) {
        guard let battle = currentBattle else { return }
        createHitEffect(at: projectile.targetPosition, color: projectile.tint)
        
        let damage: Int
        if projectile.isPlayerProjectile {
            let baseDamage = projectile.isSpecial ? battle.player.currentAttack * 2 : battle.player.currentAttack
            damage = Int(Double(baseDamage) * projectile.performance)
            battle.enemy.currentHP = max(0, battle.enemy.currentHP - damage)
        } else {
            damage = battle.enemy.currentAttack
            battle.player.currentHP = max(0, battle.player.currentHP - damage)
        }
        
        if battle.player.currentHP <= 0 {
            battleLog += "☠️ PROHRA!\n"
            endBattle()
        } else if battle.enemy.currentHP <= 0 {
            battleLog += "🎉 VÍTĚZSTVÍ!\n"
            // Zde by byla odměna
            endBattle()
        }
    }
    
    func createHitEffect(at position: CGPoint, color: Color) {
        let effect = HitEffect(imageName: "sparkle", tint: color, position: position) // OPRAVENO
        hitEffects.append(effect)
    }
    
    enum BattleParticipant { case player, enemy }
    
    func openCrate() {
        guard steps >= 1000 else { return }
        steps -= 1000
        let earnedGold = Int.random(in: 100...300)
        gold += earnedGold
        specialCurrency += 10
        addExperience(250)
        var earnedItems: [String] = []
        let numberOfItems = Int.random(in: 2...4)
        for _ in 0..<numberOfItems {
            if let randomStickman = allStickmen.filter({ $0.rarity <= .rare }).randomElement(),
               let index = playerInventory.firstIndex(where: { $0.stickman.id == randomStickman.id }) {
                let cardsAmount = Int.random(in: 1...5)
                playerInventory[index].cardCount += cardsAmount
                earnedItems.append("\(cardsAmount)x \(randomStickman.name)")
            }
        }
        lastLootMessage = "Získáno: \(earnedGold)💰, 10💎, 250 XP a \(earnedItems.joined(separator: ", "))"
    }
    
    func addExperience(_ amount: Int) {
        playerXP += amount
        while playerXP >= xpForNextLevel {
            playerXP -= xpForNextLevel
            playerLevel += 1
        }
    }

    func requestHealthKitAuthorization() {
        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        healthStore.requestAuthorization(toShare: [], read: [stepType]) { success, error in
            DispatchQueue.main.async {
                if success { self.isHealthKitAuthorized = true; self.fetchSteps() }
                else { self.isHealthKitAuthorized = false }
            }
        }
    }

    func fetchSteps() {
        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        let datePredicate = HKQuery.predicateForSamples(withStart: Calendar.current.startOfDay(for: Date()), end: Date(), options: .strictStartDate)
        let manualEntryPredicate = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeyWasUserEntered, operatorType: .notEqualTo, value: 1)
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [datePredicate, manualEntryPredicate])
        let query = HKStatisticsQuery(quantityType: stepType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, error in
            guard let result = result, let sum = result.sumQuantity() else { return }
            DispatchQueue.main.async {
                self.steps = Int(sum.doubleValue(for: .count()))
            }
        }
        healthStore.execute(query)
    }
}
