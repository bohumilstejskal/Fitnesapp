// AnimationPlayground.swift

import SwiftUI

// --- Šablona pro náš projektil (zůstává stejná) ---
struct Projectile: Identifiable {
    let id = UUID()
    var position: CGPoint
}

// --- Naše hlavní hřiště pro animace ---
struct AnimationPlayground: View {
    
    @State private var projectiles: [Projectile] = []
    let timer = Timer.publish(every: 1.0/60.0, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            // OPRAVA: Místo Image("fireball") použijeme naši novou FireballView
            ForEach(projectiles) { projectile in
                FireballView()
                    .position(projectile.position)
            }
            
            VStack {
                Spacer()
                Button("Vystřelit Ohnivou Kouli") {
                    shootFireball()
                }
                .buttonStyle(PrimaryButtonStyle(color: .orange))
                .padding()
            }
        }
        .onReceive(timer) { _ in
            updateGameTick()
        }
    }
    
    // --- Logika (zůstává stejná) ---
    
    func shootFireball() {
        let screenWidth = UIScreen.main.bounds.width
        let screenHeight = UIScreen.main.bounds.height
        let startPosition = CGPoint(x: screenWidth / 2, y: screenHeight - 100)
        let newProjectile = Projectile(position: startPosition)
        projectiles.append(newProjectile)
    }
    
    func updateGameTick() {
        for i in 0..<projectiles.count {
            projectiles[i].position.y -= 4
        }
        projectiles.removeAll { $0.position.y < -50 }
    }
}

// --- Vzhled naší ohnivé koule vytvořený z kódu ---
struct FireballView: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Color.orange)
                .blur(radius: 20)
            
            Circle()
                .fill(Color.yellow)
                .blur(radius: 10)
                .scaleEffect(0.8)
            
            Circle()
                .fill(Color.white)
                .scaleEffect(0.4)
        }
        .frame(width: 50, height: 50)
    }
}

