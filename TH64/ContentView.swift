//
//  ContentView.swift
//  TH64
//
//  Created by IGOR on 13/09/2025.
//

import SwiftUI

// MARK: - Color Scheme
extension Color {
    static let goldenOrange = Color(red: 0.957, green: 0.639, blue: 0.0) // #F4A300
    static let lightGold = Color(red: 1.0, green: 0.835, blue: 0.31) // #FFD54F
    static let deepRed = Color(red: 0.718, green: 0.11, blue: 0.11) // #B71C1C
    static let jadeGreen = Color(red: 0.18, green: 0.49, blue: 0.196) // #2E7D32
    static let royalPurple = Color(red: 0.416, green: 0.106, blue: 0.604) // #6A1B9A
}

// MARK: - Data Models
struct UserProgress: Codable {
    var completedChallenges: Int = 0
    var tigerPawBadges: Int = 0
    var luckyCharms: Int = 0
    var bambooLeaves: Int = 0
    var totalScore: Int = 0
    var gamesPlayed: Int = 0
    var playerLevel: Int = 1
    var experience: Int = 0
    var dailyChallengesCompleted: [String] = [] // Store completed challenges by date
    var lastChallengeDate: String = ""
}

struct DailyChallenge {
    let id: String
    let title: String
    let description: String
    let targetScore: Int
    let reward: String
    let icon: String
}

enum GameType {
    case bambooLeaves
    case tigerReflexes
    case memoryPattern
}

enum AppScreen {
    case onboarding
    case mainMenu
    case gameSelection
    case game(GameType)
    case challenges
    case stats
}

class GameState: ObservableObject {
    @Published var userProgress = UserProgress()
    @Published var currentScreen: AppScreen = .onboarding
    @Published var onboardingStep: Int = 0
    @Published var gameScore: Int = 0
    @Published var gameActive: Bool = false
    @Published var gameTimeRemaining: Double = 10.0
    
    // Bamboo Leaves Game
    @Published var bambooPositions: [CGPoint] = []
    
    // Tiger Reflexes Game
    @Published var tigerPosition: CGPoint = CGPoint(x: 200, y: 400)
    @Published var showTiger: Bool = false
    @Published var tigerReactionTime: Double = 0
    @Published var reactionStartTime: Date?
    
    // Memory Pattern Game
    @Published var patternSequence: [Int] = []
    @Published var playerSequence: [Int] = []
    @Published var showingPattern: Bool = false
    @Published var currentPatternIndex: Int = 0
    @Published var memoryGamePhase: MemoryGamePhase = .waiting
    
    @Published var dailyChallenges: [DailyChallenge] = []
    
    private let userDefaultsKey = "MysticWhiskersProgress"
    
    enum MemoryGamePhase {
        case waiting
        case showing
        case input
        case complete
    }
    
    init() {
        loadProgress()
        generateDailyChallenges()
    }
    
    func saveProgress() {
        if let encoded = try? JSONEncoder().encode(userProgress) {
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
        }
    }
    
    func loadProgress() {
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey),
           let decoded = try? JSONDecoder().decode(UserProgress.self, from: data) {
            userProgress = decoded
        }
    }
    
    func resetProgress() {
        userProgress = UserProgress()
        saveProgress()
    }
    
    func completeChallenge(score: Int) {
        userProgress.completedChallenges += 1
        userProgress.gamesPlayed += 1
        userProgress.totalScore += score
        userProgress.experience += score * 2
        
        // Level up system
        let requiredExp = userProgress.playerLevel * 100
        if userProgress.experience >= requiredExp {
            userProgress.playerLevel += 1
            userProgress.experience = 0
        }
        
        // Award thematic rewards based on score and level
        let levelMultiplier = max(1, userProgress.playerLevel / 3)
        if score >= 15 * levelMultiplier {
            userProgress.tigerPawBadges += 1
        }
        if score >= 10 * levelMultiplier {
            userProgress.luckyCharms += 1
        }
        if score >= 5 * levelMultiplier {
            userProgress.bambooLeaves += 1
        }
        
        saveProgress()
    }
    
    func completeDailyChallenge(_ challenge: DailyChallenge) {
        let today = getCurrentDateString()
        if !userProgress.dailyChallengesCompleted.contains(challenge.id + today) {
            userProgress.dailyChallengesCompleted.append(challenge.id + today)
            userProgress.lastChallengeDate = today
            
            // Extra rewards for daily challenges
            userProgress.experience += 50
            userProgress.tigerPawBadges += 1
            
            saveProgress()
        }
    }
    
    func generateDailyChallenges() {
        _ = getCurrentDateString()
        let challenges = [
            DailyChallenge(
                id: "bamboo_master",
                title: "Bamboo Master",
                description: "Score 20+ in Bamboo Leaves game",
                targetScore: 20,
                reward: "2 Tiger Paw Badges",
                icon: "leaf.fill"
            ),
            DailyChallenge(
                id: "quick_reflexes",
                title: "Lightning Reflexes",
                description: "React under 0.5 seconds in Tiger Reflexes",
                targetScore: 500, // milliseconds
                reward: "3 Lucky Charms",
                icon: "bolt.fill"
            ),
            DailyChallenge(
                id: "memory_champion",
                title: "Memory Champion",
                description: "Complete 5 rounds in Memory Pattern",
                targetScore: 5,
                reward: "5 Bamboo Leaves",
                icon: "brain.head.profile"
            ),
            DailyChallenge(
                id: "triple_threat",
                title: "Triple Threat",
                description: "Play all 3 games today",
                targetScore: 3,
                reward: "Special Tiger Badge",
                icon: "star.fill"
            ),
            DailyChallenge(
                id: "score_hunter",
                title: "Score Hunter",
                description: "Achieve total score of 50+ today",
                targetScore: 50,
                reward: "Mystery Reward",
                icon: "target"
            )
        ]
        
        // Show 3 random challenges per day
        dailyChallenges = Array(challenges.shuffled().prefix(3))
    }
    
    private func getCurrentDateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
    
    func isDailyChallengeCompleted(_ challenge: DailyChallenge) -> Bool {
        let today = getCurrentDateString()
        return userProgress.dailyChallengesCompleted.contains(challenge.id + today)
    }
    
    func getGameDifficulty() -> Double {
        return 1.0 + (Double(userProgress.playerLevel - 1) * 0.2)
    }
}

// MARK: - Main Content View
struct ContentView: View {
    @StateObject private var gameState = GameState()
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [Color.goldenOrange, Color.lightGold]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            // Main content
            switch gameState.currentScreen {
            case .onboarding:
                OnboardingView(gameState: gameState)
            case .mainMenu:
                MainMenuView(gameState: gameState)
            case .gameSelection:
                GameSelectionView(gameState: gameState)
            case .game(let gameType):
                GameContainerView(gameState: gameState, gameType: gameType)
            case .challenges:
                ChallengesView(gameState: gameState)
            case .stats:
                StatsView(gameState: gameState)
            }
        }
    }
}

// MARK: - Onboarding View
struct OnboardingView: View {
    @ObservedObject var gameState: GameState
    @State private var pawPositions: [CGPoint] = []
    @State private var showText = false
    @State private var showButton = false
    
    let onboardingTexts = [
        "Welcome to a mystical adventure",
        "Test your reflexes and intuition",
        "Collect magical rewards on your journey"
    ]
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Tiger paw animations
                ForEach(0..<pawPositions.count, id: \.self) { index in
                    Image(systemName: "pawprint.fill")
                        .font(.system(size: 30))
                        .foregroundColor(.deepRed.opacity(0.6))
                        .position(pawPositions[index])
                        .scaleEffect(0.8)
                        .animation(.easeInOut(duration: 1.0).delay(Double(index) * 0.3), value: pawPositions)
                }
                
                VStack(spacing: 40) {
                    Spacer()
                    
                    // Onboarding text
                    if showText && gameState.onboardingStep < onboardingTexts.count {
                        Text(onboardingTexts[gameState.onboardingStep])
                            .font(.title2)
                            .fontWeight(.medium)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                            .opacity(showText ? 1 : 0)
                            .animation(.easeInOut(duration: 0.8), value: showText)
                    }
                    
                    Spacer()
                    
                    // Navigation buttons
                    HStack(spacing: 20) {
                        if gameState.onboardingStep > 0 {
                            Button("Previous") {
                                withAnimation {
                                    gameState.onboardingStep -= 1
                                    updateContent()
                                }
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }
                        
                        if gameState.onboardingStep < onboardingTexts.count - 1 {
                            Button("Next") {
                                withAnimation {
                                    gameState.onboardingStep += 1
                                    updateContent()
                                }
                            }
                            .buttonStyle(PrimaryButtonStyle())
                        } else if showButton {
                            Button("Start") {
                                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                                    gameState.currentScreen = .mainMenu
                                }
                            }
                            .buttonStyle(PrimaryButtonStyle())
                            .scaleEffect(showButton ? 1.0 : 0.8)
                            .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.5), value: showButton)
                        }
                    }
                    .padding(.bottom, 50)
                }
            }
        }
        .onAppear {
            startPawAnimation()
            updateContent()
        }
    }
    
    private func startPawAnimation() {
        pawPositions = []
        for _ in 0..<6 {
            let x = CGFloat.random(in: 50...350)
            let y = CGFloat.random(in: 100...600)
            pawPositions.append(CGPoint(x: x, y: y))
        }
    }
    
    private func updateContent() {
        showText = false
        showButton = false
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation {
                showText = true
            }
            
            if gameState.onboardingStep == onboardingTexts.count - 1 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    withAnimation {
                        showButton = true
                    }
                }
            }
        }
        
        startPawAnimation()
    }
}

// MARK: - Main Menu View
struct MainMenuView: View {
    @ObservedObject var gameState: GameState
    
    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // App Title with level
                VStack(spacing: 10) {
                    Text("Mystic Whiskers")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    HStack {
                        Text("Level \(gameState.userProgress.playerLevel)")
                            .font(.headline)
                            .foregroundColor(.jadeGreen)
                        
                        Text("•")
                            .foregroundColor(.white.opacity(0.5))
                        
                        Text("XP: \(gameState.userProgress.experience)/\(gameState.userProgress.playerLevel * 100)")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                    }
                }
                .padding(.top, 60)
                
                // Menu Cards
                VStack(spacing: 20) {
                    MenuCard(
                        title: "Games",
                        subtitle: "Choose your challenge",
                        icon: "gamecontroller.fill",
                        color: .jadeGreen
                    ) {
                        withAnimation(.spring()) {
                            gameState.currentScreen = .gameSelection
                        }
                    }
                    
                    MenuCard(
                        title: "Daily Challenges",
                        subtitle: "Complete daily tasks",
                        icon: "calendar.badge.exclamationmark",
                        color: .royalPurple
                    ) {
                        withAnimation(.spring()) {
                            gameState.currentScreen = .challenges
                        }
                    }
                    
                    MenuCard(
                        title: "My Rewards",
                        subtitle: "View your collection",
                        icon: "gift.fill",
                        color: .deepRed
                    ) {
                        withAnimation(.spring()) {
                            gameState.currentScreen = .stats
                        }
                    }
                }
                .padding(.horizontal, 20)
                
                Spacer(minLength: 50)
            }
        }
    }
}

// MARK: - Game Selection View
struct GameSelectionView: View {
    @ObservedObject var gameState: GameState
    
    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // Header
                HStack {
                    Button(action: {
                        gameState.currentScreen = .mainMenu
                    }) {
                        Image(systemName: "arrow.left")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                    
                    Spacer()
                    
                    Text("Choose Your Game")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    // Invisible spacer for balance
                    Image(systemName: "arrow.left")
                        .font(.title2)
                        .foregroundColor(.clear)
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)
                
                // Game Cards
                VStack(spacing: 20) {
                    GameCard(
                        title: "Bamboo Leaves",
                        subtitle: "Tap the falling leaves",
                        difficulty: "Level \(gameState.userProgress.playerLevel)",
                        icon: "leaf.fill",
                        color: .jadeGreen
                    ) {
                        withAnimation(.spring()) {
                            gameState.currentScreen = .game(.bambooLeaves)
                        }
                    }
                    
                    GameCard(
                        title: "Tiger Reflexes",
                        subtitle: "Test your reaction time",
                        difficulty: "Lightning Fast",
                        icon: "bolt.fill",
                        color: .deepRed
                    ) {
                        withAnimation(.spring()) {
                            gameState.currentScreen = .game(.tigerReflexes)
                        }
                    }
                    
                    GameCard(
                        title: "Memory Pattern",
                        subtitle: "Remember the sequence",
                        difficulty: "Mind Bending",
                        icon: "brain.head.profile",
                        color: .royalPurple
                    ) {
                        withAnimation(.spring()) {
                            gameState.currentScreen = .game(.memoryPattern)
                        }
                    }
                }
                .padding(.horizontal, 20)
                
                Spacer(minLength: 50)
            }
        }
    }
}

// MARK: - Game Card Component
struct GameCard: View {
    let title: String
    let subtitle: String
    let difficulty: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.1)) {
                isPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.easeInOut(duration: 0.1)) {
                    isPressed = false
                }
                action()
            }
        }) {
            VStack(spacing: 15) {
                HStack(spacing: 15) {
                    Image(systemName: icon)
                        .font(.system(size: 32, weight: .medium))
                        .foregroundColor(.white)
                        .frame(width: 60, height: 60)
                        .background(color)
                        .clipShape(Circle())
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text(subtitle)
                            .font(.body)
                            .foregroundColor(.white.opacity(0.8))
                        
                        Text(difficulty)
                            .font(.caption)
                            .foregroundColor(color)
                            .fontWeight(.semibold)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white.opacity(0.8))
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.white.opacity(0.15))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(color.opacity(0.5), lineWidth: 2)
                    )
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Challenges View
struct ChallengesView: View {
    @ObservedObject var gameState: GameState
    
    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // Header
                HStack {
                    Button(action: {
                        gameState.currentScreen = .mainMenu
                    }) {
                        Image(systemName: "arrow.left")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                    
                    Spacer()
                    
                    Text("Daily Challenges")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    // Invisible spacer for balance
                    Image(systemName: "arrow.left")
                        .font(.title2)
                        .foregroundColor(.clear)
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)
                
                // Challenge Cards
                VStack(spacing: 15) {
                    ForEach(gameState.dailyChallenges, id: \.id) { challenge in
                        ChallengeCard(
                            challenge: challenge,
                            isCompleted: gameState.isDailyChallengeCompleted(challenge),
                            gameState: gameState
                        )
                    }
                }
                .padding(.horizontal, 20)
                
                Spacer(minLength: 50)
            }
        }
        .onAppear {
            gameState.generateDailyChallenges()
        }
    }
}

// MARK: - Challenge Card Component
struct ChallengeCard: View {
    let challenge: DailyChallenge
    let isCompleted: Bool
    @ObservedObject var gameState: GameState
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: challenge.icon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 50, height: 50)
                    .background(isCompleted ? Color.jadeGreen : Color.royalPurple)
                    .clipShape(Circle())
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(challenge.title)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                    
                    Text(challenge.description)
                        .font(.body)
                        .foregroundColor(.white.opacity(0.8))
                }
                
                Spacer()
                
                if isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.jadeGreen)
                } else {
                    Button("Play") {
                        // Navigate to appropriate game
                        if challenge.id.contains("bamboo") {
                            gameState.currentScreen = .game(.bambooLeaves)
                        } else if challenge.id.contains("reflex") {
                            gameState.currentScreen = .game(.tigerReflexes)
                        } else if challenge.id.contains("memory") {
                            gameState.currentScreen = .game(.memoryPattern)
                        } else {
                            gameState.currentScreen = .gameSelection
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
            }
            
            HStack {
                Text("Reward:")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
                
                Text(challenge.reward)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.lightGold)
                
                Spacer()
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.white.opacity(isCompleted ? 0.1 : 0.15))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isCompleted ? Color.jadeGreen.opacity(0.5) : Color.white.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

// MARK: - Game Container View
struct GameContainerView: View {
    @ObservedObject var gameState: GameState
    let gameType: GameType
    
    var body: some View {
        switch gameType {
        case .bambooLeaves:
            BambooLeavesGameView(gameState: gameState)
        case .tigerReflexes:
            TigerReflexesGameView(gameState: gameState)
        case .memoryPattern:
            MemoryPatternGameView(gameState: gameState)
        }
    }
}

// MARK: - Bamboo Leaves Game View
struct BambooLeavesGameView: View {
    @ObservedObject var gameState: GameState
    @State private var timer: Timer?
    @State private var bambooTimer: Timer?
    
    var difficulty: Double {
        gameState.getGameDifficulty()
    }
    
    var gameTime: Double {
        max(8.0, 12.0 - (difficulty - 1.0) * 2.0) // Shorter time at higher levels
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                VStack(spacing: 0) {
                    // Header with progress and score
                    VStack(spacing: 15) {
                        HStack {
                            Button(action: {
                                stopGame()
                                gameState.currentScreen = .gameSelection
                            }) {
                                Image(systemName: "arrow.left")
                                    .font(.title2)
                                    .foregroundColor(.white)
                            }
                            
                            Spacer()
                            
                            VStack(spacing: 4) {
                                Text("Score: \(gameState.gameScore)")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                
                                Text("Level \(gameState.userProgress.playerLevel)")
                                    .font(.caption)
                                    .foregroundColor(.jadeGreen)
                            }
                        }
                        
                        // Progress bar
                        ProgressView(value: gameState.gameTimeRemaining, total: gameTime)
                            .progressViewStyle(LinearProgressViewStyle(tint: .jadeGreen))
                            .scaleEffect(x: 1, y: 4, anchor: .center)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        
                        Text("Time: \(Int(gameState.gameTimeRemaining))")
                            .font(.subheadline)
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 60)
                    .padding(.bottom, 20)
                    
                    // Game area
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(.white.opacity(0.2), lineWidth: 1)
                            )
                        
                        if !gameState.gameActive {
                            VStack(spacing: 20) {
                                Image(systemName: "leaf.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.jadeGreen)
                                
                                Text("Bamboo Leaf Challenge")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                
                                Text("Tap the bamboo leaves as they appear!\nDifficulty: x\(String(format: "%.1f", difficulty))")
                                    .font(.body)
                                    .foregroundColor(.white.opacity(0.8))
                                    .multilineTextAlignment(.center)
                                
                                Button("Start Game") {
                                    startGame()
                                }
                                .buttonStyle(PrimaryButtonStyle())
                            }
                        } else {
                            // Active game area with bamboo leaves
                            ForEach(0..<gameState.bambooPositions.count, id: \.self) { index in
                                Button(action: {
                                    tapBamboo(at: index)
                                }) {
                                    Image(systemName: "leaf.fill")
                                        .font(.system(size: 30))
                                        .foregroundColor(.jadeGreen)
                                        .background(
                                            Circle()
                                                .fill(.white.opacity(0.2))
                                                .frame(width: 50, height: 50)
                                        )
                                }
                                .position(gameState.bambooPositions[index])
                                .transition(.scale.combined(with: .opacity))
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    
                    Spacer()
                }
                
                // Game over overlay
                if gameState.gameTimeRemaining <= 0 && gameState.gameActive {
                    GameOverOverlay(gameState: gameState) {
                        gameState.completeChallenge(score: gameState.gameScore)
                        gameState.currentScreen = .gameSelection
                    }
                }
            }
        }
        .onDisappear {
            stopGame()
        }
    }
    
    private func startGame() {
        gameState.gameActive = true
        gameState.gameScore = 0
        gameState.gameTimeRemaining = gameTime
        gameState.bambooPositions = []
        
        // Game timer
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            gameState.gameTimeRemaining -= 0.1
            if gameState.gameTimeRemaining <= 0 {
                stopGame()
            }
        }
        
        // Bamboo spawn timer (faster at higher levels)
        let spawnInterval = max(0.3, 1.0 / difficulty)
        bambooTimer = Timer.scheduledTimer(withTimeInterval: spawnInterval, repeats: true) { _ in
            spawnBamboo()
        }
        
        spawnBamboo() // Initial bamboo
    }
    
    private func stopGame() {
        gameState.gameActive = false
        timer?.invalidate()
        bambooTimer?.invalidate()
        timer = nil
        bambooTimer = nil
    }
    
    private func spawnBamboo() {
        let maxBamboo = min(8, Int(3 + difficulty))
        guard gameState.gameActive && gameState.bambooPositions.count < maxBamboo else { return }
        
        let newPosition = CGPoint(
            x: CGFloat.random(in: 80...320),
            y: CGFloat.random(in: 200...500)
        )
        
        withAnimation(.spring()) {
            gameState.bambooPositions.append(newPosition)
        }
        
        // Remove bamboo after shorter time at higher levels
        let lifespan = max(1.0, 2.5 - (difficulty - 1.0) * 0.3)
        DispatchQueue.main.asyncAfter(deadline: .now() + lifespan) {
            if gameState.bambooPositions.contains(newPosition) {
                withAnimation(.easeOut) {
                    gameState.bambooPositions.removeAll { $0 == newPosition }
                }
            }
        }
    }
    
    private func tapBamboo(at index: Int) {
        guard index < gameState.bambooPositions.count else { return }
        
        _ = withAnimation(.easeOut(duration: 0.2)) {
            gameState.bambooPositions.remove(at: index)
        }
        
        gameState.gameScore += Int(difficulty) // More points at higher levels
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
    }
}

// MARK: - Tiger Reflexes Game View
struct TigerReflexesGameView: View {
    @ObservedObject var gameState: GameState
    @State private var timer: Timer?
    @State private var waitTime: Double = 0
    @State private var gamePhase: ReflexGamePhase = .waiting
    @State private var roundsCompleted: Int = 0
    @State private var totalReactionTime: Double = 0
    
    enum ReflexGamePhase {
        case waiting
        case ready
        case show
        case tooEarly
        case complete
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                VStack(spacing: 0) {
                    // Header
                    VStack(spacing: 15) {
                        HStack {
                            Button(action: {
                                stopGame()
                                gameState.currentScreen = .gameSelection
                            }) {
                                Image(systemName: "arrow.left")
                                    .font(.title2)
                                    .foregroundColor(.white)
                            }
                            
                            Spacer()
                            
                            VStack(spacing: 4) {
                                Text("Round: \(roundsCompleted + 1)/5")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                
                                if totalReactionTime > 0 {
                                    Text("Avg: \(Int(totalReactionTime / Double(roundsCompleted)))ms")
                                        .font(.caption)
                                        .foregroundColor(.jadeGreen)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 60)
                    .padding(.bottom, 20)
                    
                    // Game area
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(.white.opacity(0.2), lineWidth: 1)
                            )
                        
                        if gamePhase == .waiting {
                            VStack(spacing: 20) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.deepRed)
                                
                                Text("Tiger Reflexes")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                
                                Text("Tap the tiger as soon as it appears!\nBe ready, but don't tap too early.")
                                    .font(.body)
                                    .foregroundColor(.white.opacity(0.8))
                                    .multilineTextAlignment(.center)
                                
                                Button("Start Game") {
                                    startReflexGame()
                                }
                                .buttonStyle(PrimaryButtonStyle())
                            }
                        } else if gamePhase == .ready {
                            VStack(spacing: 20) {
                                Text("Get Ready...")
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                
                                Text("Wait for the tiger to appear!")
                                    .font(.body)
                                    .foregroundColor(.white.opacity(0.8))
                            }
                        } else if gamePhase == .show {
                            Button(action: {
                                tigerTapped()
                            }) {
                                Image(systemName: "pawprint.fill")
                                    .font(.system(size: 80))
                                    .foregroundColor(.deepRed)
                                    .background(
                                        Circle()
                                            .fill(.white.opacity(0.3))
                                            .frame(width: 120, height: 120)
                                    )
                            }
                            .position(gameState.tigerPosition)
                            .scaleEffect(gameState.showTiger ? 1.0 : 0.0)
                            .animation(.spring(response: 0.3), value: gameState.showTiger)
                        } else if gamePhase == .tooEarly {
                            VStack(spacing: 20) {
                                Text("Too Early!")
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundColor(.deepRed)
                                
                                Text("Wait for the tiger to appear")
                                    .font(.body)
                                    .foregroundColor(.white.opacity(0.8))
                                
                                Button("Try Again") {
                                    startReflexGame()
                                }
                                .buttonStyle(PrimaryButtonStyle())
                            }
                        } else if gamePhase == .complete {
                            VStack(spacing: 20) {
                                Text("Great Reflexes!")
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundColor(.jadeGreen)
                                
                                Text("Average Reaction Time:")
                                    .font(.body)
                                    .foregroundColor(.white.opacity(0.8))
                                
                                Text("\(Int(totalReactionTime / 5))ms")
                                    .font(.largeTitle)
                                    .fontWeight(.bold)
                                    .foregroundColor(.lightGold)
                                
                                Button("Continue") {
                                    let avgReactionTime = totalReactionTime / 5
                                    let score = max(1, Int(1000 / avgReactionTime)) // Better reaction = higher score
                                    gameState.completeChallenge(score: score)
                                    gameState.currentScreen = .gameSelection
                                }
                                .buttonStyle(PrimaryButtonStyle())
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if gamePhase == .ready {
                            gamePhase = .tooEarly
                            timer?.invalidate()
                        }
                    }
                    
                    Spacer()
                }
            }
        }
        .onDisappear {
            stopGame()
        }
    }
    
    private func startReflexGame() {
        gamePhase = .ready
        roundsCompleted = 0
        totalReactionTime = 0
        nextRound()
    }
    
    private func nextRound() {
        gamePhase = .ready
        gameState.showTiger = false
        
        // Random wait time between 1-4 seconds
        waitTime = Double.random(in: 1.0...4.0)
        
        timer = Timer.scheduledTimer(withTimeInterval: waitTime, repeats: false) { _ in
            showTiger()
        }
    }
    
    private func showTiger() {
        gamePhase = .show
        gameState.tigerPosition = CGPoint(
            x: CGFloat.random(in: 100...300),
            y: CGFloat.random(in: 250...450)
        )
        gameState.showTiger = true
        gameState.reactionStartTime = Date()
    }
    
    private func tigerTapped() {
        guard let startTime = gameState.reactionStartTime else { return }
        
        let reactionTime = Date().timeIntervalSince(startTime) * 1000 // Convert to milliseconds
        gameState.tigerReactionTime = reactionTime
        totalReactionTime += reactionTime
        roundsCompleted += 1
        
        gameState.showTiger = false
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        if roundsCompleted < 5 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                nextRound()
            }
        } else {
            gamePhase = .complete
        }
    }
    
    private func stopGame() {
        timer?.invalidate()
        timer = nil
    }
}

// MARK: - Memory Pattern Game View
struct MemoryPatternGameView: View {
    @ObservedObject var gameState: GameState
    @State private var timer: Timer?
    @State private var round: Int = 1
    @State private var showInstructions = true
    @State private var isFirstGame = true
    @State private var tutorialStep = 0
    @State private var showTutorialOverlay = false
    
    let gridSize = 3
    let colors: [Color] = [.jadeGreen, .deepRed, .royalPurple, .lightGold]
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                VStack(spacing: 0) {
                    // Header
                    VStack(spacing: 15) {
                        HStack {
                            Button(action: {
                                stopGame()
                                gameState.currentScreen = .gameSelection
                            }) {
                                Image(systemName: "arrow.left")
                                    .font(.title2)
                                    .foregroundColor(.white)
                            }
                            
                            Spacer()
                            
                            VStack(spacing: 4) {
                                Text("Round: \(round)")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                
                                Text("Pattern: \(gameState.patternSequence.count)")
                                    .font(.caption)
                                    .foregroundColor(.jadeGreen)
                            }
                            
                            Spacer()
                            
                            if !showInstructions {
                                Button(action: {
                                    showTutorialOverlay = true
                                }) {
                                    Image(systemName: "questionmark.circle")
                                        .font(.title2)
                                        .foregroundColor(.white.opacity(0.7))
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 60)
                    .padding(.bottom, 20)
                    
                    // Game area
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(.white.opacity(0.2), lineWidth: 1)
                            )
                        
                        if showInstructions {
                            VStack(spacing: 20) {
                                Image(systemName: "brain.head.profile")
                                    .font(.system(size: 60))
                                    .foregroundColor(.royalPurple)
                                
                                Text("Memory Pattern")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                
                                VStack(spacing: 12) {
                                    Text("🧠 How to Play:")
                                        .font(.headline)
                                        .foregroundColor(.lightGold)
                                    
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack {
                                            Text("1️⃣")
                                            Text("Watch which squares light up")
                                                .foregroundColor(.white.opacity(0.9))
                                        }
                                        
                                        HStack {
                                            Text("2️⃣")
                                            Text("Remember the lighting order")
                                                .foregroundColor(.white.opacity(0.9))
                                        }
                                        
                                        HStack {
                                            Text("3️⃣")
                                            Text("Repeat the sequence")
                                                .foregroundColor(.white.opacity(0.9))
                                        }
                                        
                                        HStack {
                                            Text("⚡")
                                            Text("Each round adds +1 element")
                                                .foregroundColor(.jadeGreen)
                                        }
                                    }
                                    .font(.body)
                                }
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(.white.opacity(0.1))
                                )
                                
                                Button(isFirstGame ? "Start Tutorial" : "Start Game") {
                                    if isFirstGame {
                                        startTutorial()
                                    } else {
                                        startMemoryGame()
                                    }
                                }
                                .buttonStyle(PrimaryButtonStyle())
                            }
                            .padding(.horizontal, 30)
                        } else {
                            VStack(spacing: 20) {
                                // Status text with better explanations
                                VStack(spacing: 8) {
                                    Group {
                                        if gameState.memoryGamePhase == .showing {
                                            VStack(spacing: 4) {
                                                Text("👀 WATCH CAREFULLY")
                                                    .font(.headline)
                                                    .fontWeight(.bold)
                                                    .foregroundColor(.lightGold)
                                                
                                                Text("Remember the order of lighting squares")
                                                    .font(.body)
                                                    .foregroundColor(.white.opacity(0.8))
                                            }
                                        } else if gameState.memoryGamePhase == .input {
                                            VStack(spacing: 4) {
                                                Text("👆 REPEAT THE SEQUENCE")
                                                    .font(.headline)
                                                    .fontWeight(.bold)
                                                    .foregroundColor(.jadeGreen)
                                                
                                                Text("Tap squares in the same order (\(gameState.playerSequence.count)/\(gameState.patternSequence.count))")
                                                    .font(.body)
                                                    .foregroundColor(.white.opacity(0.8))
                                            }
                                        } else if gameState.memoryGamePhase == .complete {
                                            VStack(spacing: 4) {
                                                Text("🎉 EXCELLENT!")
                                                    .font(.headline)
                                                    .fontWeight(.bold)
                                                    .foregroundColor(.jadeGreen)
                                                
                                                Text("Moving to next round...")
                                                    .font(.body)
                                                    .foregroundColor(.white.opacity(0.8))
                                            }
                                        } else if gameState.memoryGamePhase == .waiting {
                                            VStack(spacing: 4) {
                                                Text("⏳ GET READY")
                                                    .font(.headline)
                                                    .fontWeight(.bold)
                                                    .foregroundColor(.royalPurple)
                                                
                                                Text("The sequence will start showing now")
                                                    .font(.body)
                                                    .foregroundColor(.white.opacity(0.8))
                                            }
                                        }
                                    }
                                }
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                                
                                // Pattern grid
                                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: gridSize), spacing: 12) {
                                    ForEach(0..<9, id: \.self) { index in
                                        PatternSquare(
                                            index: index,
                                            isHighlighted: gameState.memoryGamePhase == .showing && 
                                                           gameState.currentPatternIndex < gameState.patternSequence.count && 
                                                           gameState.patternSequence[gameState.currentPatternIndex] == index,
                                            isEnabled: gameState.memoryGamePhase == .input,
                                            color: colors[index % colors.count],
                                            showNumber: gameState.memoryGamePhase == .input && gameState.playerSequence.contains(index)
                                        ) {
                                            if gameState.memoryGamePhase == .input {
                                                patternSquareTapped(index)
                                            }
                                        }
                                    }
                                }
                                .padding(.horizontal, 40)
                                
                                // Progress indicator for input phase
                                if gameState.memoryGamePhase == .input {
                                    HStack(spacing: 8) {
                                        ForEach(0..<gameState.patternSequence.count, id: \.self) { index in
                                            Circle()
                                                .fill(index < gameState.playerSequence.count ? Color.jadeGreen : Color.white.opacity(0.3))
                                                .frame(width: 12, height: 12)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    
                    Spacer()
                }
                
                // Tutorial overlay
                if showTutorialOverlay {
                    TutorialOverlay {
                        showTutorialOverlay = false
                    }
                }
                
                // Game over overlay
                if round > 5 {
                    VStack(spacing: 20) {
                        Text("🧠 Memory Master!")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text("Rounds completed: \(round - 1)")
                            .font(.title2)
                            .foregroundColor(.white)
                        
                        VStack(spacing: 8) {
                            Text("Your memory is impressive!")
                                .font(.body)
                                .foregroundColor(.lightGold)
                            
                            Text("Rewards earned:")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                        }
                        
                        Button("Continue") {
                            gameState.completeChallenge(score: (round - 1) * 5)
                            gameState.currentScreen = .gameSelection
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    .padding(30)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.goldenOrange.opacity(0.95))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(.white.opacity(0.3), lineWidth: 1)
                            )
                    )
                    .padding(.horizontal, 40)
                }
                
                // Wrong answer overlay
                if round > 5 && gameState.memoryGamePhase == .complete {
                    VStack(spacing: 20) {
                        Text("😅 Oops!")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text("Wrong sequence")
                            .font(.title2)
                            .foregroundColor(.white)
                        
                        Text("Rounds completed: \(round - 1)")
                            .font(.body)
                            .foregroundColor(.lightGold)
                        
                        Button("Try Again") {
                            restartGame()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        
                        Button("Exit") {
                            gameState.completeChallenge(score: max(1, (round - 1) * 3))
                            gameState.currentScreen = .gameSelection
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                    .padding(30)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.deepRed.opacity(0.9))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(.white.opacity(0.3), lineWidth: 1)
                            )
                    )
                    .padding(.horizontal, 40)
                }
            }
        }
        .onDisappear {
            stopGame()
        }
    }
    
    private func startTutorial() {
        showInstructions = false
        isFirstGame = false
        round = 1
        gameState.patternSequence = [4] // Start with center square
        gameState.playerSequence = []
        gameState.currentPatternIndex = 0
        gameState.memoryGamePhase = .waiting
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            showPattern()
        }
    }
    
    private func startMemoryGame() {
        showInstructions = false
        round = 1
        gameState.patternSequence = []
        gameState.playerSequence = []
        gameState.currentPatternIndex = 0
        gameState.memoryGamePhase = .waiting
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            nextRound()
        }
    }
    
    private func restartGame() {
        round = 1
        gameState.patternSequence = []
        gameState.playerSequence = []
        gameState.currentPatternIndex = 0
        gameState.memoryGamePhase = .waiting
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            nextRound()
        }
    }
    
    private func nextRound() {
        gameState.patternSequence.append(Int.random(in: 0..<9))
        gameState.playerSequence = []
        gameState.currentPatternIndex = 0
        gameState.memoryGamePhase = .showing
        
        showPattern()
    }
    
    private func showPattern() {
        guard gameState.currentPatternIndex < gameState.patternSequence.count else {
            // Pattern shown, now wait for input
            gameState.memoryGamePhase = .input
            return
        }
        
        timer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { _ in
            gameState.currentPatternIndex += 1
            showPattern()
        }
    }
    
    private func patternSquareTapped(_ index: Int) {
        gameState.playerSequence.append(index)
        
        // Check if correct so far
        let currentStep = gameState.playerSequence.count - 1
        if gameState.playerSequence[currentStep] != gameState.patternSequence[currentStep] {
            // Wrong! Show game over
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                round = 6 // Trigger wrong answer overlay
            }
            return
        }
        
        // Check if pattern is complete
        if gameState.playerSequence.count == gameState.patternSequence.count {
            gameState.memoryGamePhase = .complete
            round += 1
            
            if round <= 5 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    nextRound()
                }
            }
        }
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
    }
    
    private func stopGame() {
        timer?.invalidate()
        timer = nil
    }
}

// MARK: - Tutorial Overlay
struct TutorialOverlay: View {
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.8)
                .ignoresSafeArea()
                .onTapGesture {
                    onDismiss()
                }
            
            VStack(spacing: 20) {
                Text("📚 How to Play")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                VStack(alignment: .leading, spacing: 15) {
                    TutorialStep(
                        number: "1",
                        title: "Observation",
                        description: "Squares will light up one by one. Watch the order carefully!",
                        color: .lightGold
                    )
                    
                    TutorialStep(
                        number: "2",
                        title: "Memorization",
                        description: "Try to remember the sequence. You can mentally repeat or count.",
                        color: .jadeGreen
                    )
                    
                    TutorialStep(
                        number: "3",
                        title: "Repetition",
                        description: "Tap the squares in the same order they lit up.",
                        color: .royalPurple
                    )
                    
                    TutorialStep(
                        number: "⚡",
                        title: "Difficulty",
                        description: "Each round adds one more square to the sequence.",
                        color: .deepRed
                    )
                }
                
                Button("Got it!") {
                    onDismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(30)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.goldenOrange.opacity(0.95))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(.white.opacity(0.3), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 30)
        }
    }
}

// MARK: - Tutorial Step Component
struct TutorialStep: View {
    let number: String
    let title: String
    let description: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 15) {
            Text(number)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(width: 40, height: 40)
                .background(color)
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                
                Text(description)
                    .font(.body)
                    .foregroundColor(.white.opacity(0.8))
            }
        }
    }
}

// MARK: - Pattern Square Component
struct PatternSquare: View {
    let index: Int
    let isHighlighted: Bool
    let isEnabled: Bool
    let color: Color
    let showNumber: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            RoundedRectangle(cornerRadius: 12)
                .fill(isHighlighted ? color : color.opacity(0.3))
                .frame(height: 80)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(color, lineWidth: 2)
                )
                .overlay(
                    // Show checkmark when tapped in input phase
                    Group {
                        if showNumber {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title2)
                                .foregroundColor(.white)
                                .background(
                                    Circle()
                                        .fill(Color.jadeGreen)
                                        .frame(width: 30, height: 30)
                                )
                        }
                    }
                )
                .scaleEffect(isHighlighted ? 1.1 : 1.0)
                .animation(.easeInOut(duration: 0.3), value: isHighlighted)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: showNumber)
        }
        .disabled(!isEnabled)
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Menu Card Component
struct MenuCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.1)) {
                isPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.easeInOut(duration: 0.1)) {
                    isPressed = false
                }
                action()
            }
        }) {
            HStack(spacing: 15) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 50, height: 50)
                    .background(color)
                    .clipShape(Circle())
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                    
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(.white.opacity(0.15))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(.white.opacity(0.2), lineWidth: 1)
                    )
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Game Over Overlay
struct GameOverOverlay: View {
    @ObservedObject var gameState: GameState
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                Text("Game Over!")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Final Score: \(gameState.gameScore)")
                    .font(.title2)
                    .foregroundColor(.white)
                
                VStack(spacing: 10) {
                    if gameState.gameScore >= 15 {
                        RewardItem(icon: "pawprint.fill", name: "Tiger Paw Badge", color: .deepRed)
                    }
                    if gameState.gameScore >= 10 {
                        RewardItem(icon: "sparkles", name: "Lucky Charm", color: .royalPurple)
                    }
                    if gameState.gameScore >= 5 {
                        RewardItem(icon: "leaf.fill", name: "Bamboo Leaf", color: .jadeGreen)
                    }
                }
                
                Button("Continue") {
                    onDismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(30)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.goldenOrange.opacity(0.95))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(.white.opacity(0.3), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 40)
        }
        .transition(.scale.combined(with: .opacity))
    }
}

// MARK: - Stats View
struct StatsView: View {
    @ObservedObject var gameState: GameState
    @State private var showResetAlert = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // Header
                HStack {
                    Button(action: {
                        gameState.currentScreen = .mainMenu
                    }) {
                        Image(systemName: "arrow.left")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                    
                    Spacer()
                    
                    Text("My Progress")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    // Invisible spacer for balance
                    Image(systemName: "arrow.left")
                        .font(.title2)
                        .foregroundColor(.clear)
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)
                
                // Level Progress
                VStack(spacing: 15) {
                    Text("Level \(gameState.userProgress.playerLevel)")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.jadeGreen)
                    
                    ProgressView(value: Double(gameState.userProgress.experience), total: Double(gameState.userProgress.playerLevel * 100))
                        .progressViewStyle(LinearProgressViewStyle(tint: .jadeGreen))
                        .scaleEffect(x: 1, y: 6, anchor: .center)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    
                    Text("XP: \(gameState.userProgress.experience)/\(gameState.userProgress.playerLevel * 100)")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                }
                .padding(.horizontal, 20)
                
                // Statistics Cards
                VStack(spacing: 20) {
                    StatCard(
                        title: "Games Played",
                        value: "\(gameState.userProgress.gamesPlayed)",
                        icon: "gamecontroller.fill",
                        color: .jadeGreen
                    )
                    
                    StatCard(
                        title: "Total Score",
                        value: "\(gameState.userProgress.totalScore)",
                        icon: "star.fill",
                        color: .royalPurple
                    )
                    
                    StatCard(
                        title: "Challenges Completed",
                        value: "\(gameState.userProgress.completedChallenges)",
                        icon: "checkmark.circle.fill",
                        color: .deepRed
                    )
                }
                .padding(.horizontal, 20)
                
                // Rewards Section
                VStack(spacing: 15) {
                    Text("My Rewards")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                    
                    VStack(spacing: 12) {
                        RewardCard(
                            icon: "pawprint.fill",
                            name: "Tiger Paw Badges",
                            count: gameState.userProgress.tigerPawBadges,
                            color: .deepRed
                        )
                        
                        RewardCard(
                            icon: "sparkles",
                            name: "Lucky Charms",
                            count: gameState.userProgress.luckyCharms,
                            color: .royalPurple
                        )
                        
                        RewardCard(
                            icon: "leaf.fill",
                            name: "Bamboo Leaves",
                            count: gameState.userProgress.bambooLeaves,
                            color: .jadeGreen
                        )
                    }
                    .padding(.horizontal, 20)
                }
                
                // Reset Button
                Button("Reset Progress") {
                    showResetAlert = true
                }
                .buttonStyle(SecondaryButtonStyle())
                .padding(.horizontal, 20)
                .padding(.bottom, 50)
            }
        }
        .alert("Reset Progress", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                gameState.resetProgress()
            }
        } message: {
            Text("Are you sure you want to reset all your progress? This action cannot be undone.")
        }
    }
}

// MARK: - Stat Card Component
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 50, height: 50)
                .background(color)
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
            
            Spacer()
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.white.opacity(0.15))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

// MARK: - Reward Card Component
struct RewardCard: View {
    let icon: String
    let name: String
    let count: Int
    let color: Color
    
    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 40, height: 40)
                .background(color)
                .clipShape(Circle())
            
            Text(name)
                .font(.body)
                .fontWeight(.medium)
                .foregroundColor(.white)
            
            Spacer()
            
            Text("\(count)")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(color.opacity(0.3))
                )
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.white.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.white.opacity(0.15), lineWidth: 1)
                )
        )
    }
}

// MARK: - Reward Item Component
struct RewardItem: View {
    let icon: String
    let name: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(color)
            
            Text(name)
                .font(.body)
                .foregroundColor(.white)
        }
    }
}

// MARK: - Button Styles
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 30)
            .padding(.vertical, 15)
            .background(Color.deepRed)
            .clipShape(RoundedRectangle(cornerRadius: 25))
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.medium))
            .foregroundColor(.white)
            .padding(.horizontal, 25)
            .padding(.vertical, 12)
            .background(Color.white.opacity(0.2))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(.white.opacity(0.3), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    ContentView()
}