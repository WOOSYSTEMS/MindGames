import SwiftUI
import GoogleMobileAds

class ReactionTimeViewModel: ObservableObject {
    @Published var gameState: GameState = .ready
    @Published var reactionTime: Int = 0
    @Published var bestTime: Int = 0
    @Published var attempts: [Int] = []
    @Published var currentAttempt = 0
    @Published var tooEarly = false

    private var startTime: Date?
    private var waitTimer: Timer?

    let totalAttempts = 5

    enum GameState {
        case ready
        case waiting
        case go
        case result
        case finished
    }

    init() {
        bestTime = UserDefaults.standard.integer(forKey: "ReactionTimeBest")
        if bestTime == 0 { bestTime = 9999 }
    }

    func startGame() {
        attempts = []
        currentAttempt = 0
        tooEarly = false
        startRound()
    }

    func startRound() {
        gameState = .waiting
        tooEarly = false

        // Random delay between 1.5 and 4 seconds
        let delay = Double.random(in: 1.5...4.0)

        waitTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            self?.showGreen()
        }
    }

    func showGreen() {
        gameState = .go
        startTime = Date()
    }

    func tap() {
        switch gameState {
        case .waiting:
            // Too early!
            waitTimer?.invalidate()
            tooEarly = true
            gameState = .result
        case .go:
            // Calculate reaction time
            if let start = startTime {
                reactionTime = Int(Date().timeIntervalSince(start) * 1000)
                attempts.append(reactionTime)
                currentAttempt += 1
                gameState = .result

                if reactionTime < bestTime {
                    bestTime = reactionTime
                    UserDefaults.standard.set(bestTime, forKey: "ReactionTimeBest")
                }
            }
        default:
            break
        }
    }

    func nextRound() {
        if currentAttempt >= totalAttempts {
            gameState = .finished
            AdManager.shared.showInterstitialAd()
        } else {
            startRound()
        }
    }

    var averageTime: Int {
        guard !attempts.isEmpty else { return 0 }
        return attempts.reduce(0, +) / attempts.count
    }
}

struct ReactionTimeGame: View {
    @StateObject private var viewModel = ReactionTimeViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()
                .onTapGesture {
                    handleTap()
                }

            VStack(spacing: 20) {
                // Header (always visible)
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .foregroundColor(.white)
                    }

                    Spacer()

                    Text("Reaction Time")
                        .font(.title2.bold())
                        .foregroundColor(.white)

                    Spacer()

                    Button(action: { viewModel.startGame() }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                }
                .padding(.horizontal)
                .padding(.top)

                Spacer()

                // Main Content
                VStack(spacing: 20) {
                    switch viewModel.gameState {
                    case .ready:
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.white)

                        Text("Reaction Time Test")
                            .font(.title.bold())
                            .foregroundColor(.white)

                        Text("Tap as fast as you can when the screen turns green!")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)

                        if viewModel.bestTime < 9999 {
                            Text("Best: \(viewModel.bestTime)ms")
                                .font(.headline)
                                .foregroundColor(.yellow)
                        }

                        Button(action: { viewModel.startGame() }) {
                            Text("Start")
                                .font(.headline)
                                .foregroundColor(.blue)
                                .padding()
                                .frame(width: 200)
                                .background(Color.white)
                                .cornerRadius(15)
                        }
                        .padding(.top, 20)

                    case .waiting:
                        Image(systemName: "hourglass")
                            .font(.system(size: 80))
                            .foregroundColor(.white)

                        Text("Wait for green...")
                            .font(.title.bold())
                            .foregroundColor(.white)

                        Text("Attempt \(viewModel.currentAttempt + 1) of \(viewModel.totalAttempts)")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))

                    case .go:
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.white)

                        Text("TAP NOW!")
                            .font(.largeTitle.bold())
                            .foregroundColor(.white)

                    case .result:
                        if viewModel.tooEarly {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 80))
                                .foregroundColor(.white)

                            Text("Too Early!")
                                .font(.title.bold())
                                .foregroundColor(.white)

                            Text("Wait for the green screen")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.8))

                            Button(action: { viewModel.startRound() }) {
                                Text("Try Again")
                                    .font(.headline)
                                    .foregroundColor(.red)
                                    .padding()
                                    .frame(width: 200)
                                    .background(Color.white)
                                    .cornerRadius(15)
                            }
                            .padding(.top, 20)
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 80))
                                .foregroundColor(.white)

                            Text("\(viewModel.reactionTime)ms")
                                .font(.system(size: 60, weight: .bold))
                                .foregroundColor(.white)

                            Text(reactionRating)
                                .font(.title2)
                                .foregroundColor(.white.opacity(0.9))

                            Button(action: { viewModel.nextRound() }) {
                                Text(viewModel.currentAttempt >= viewModel.totalAttempts ? "See Results" : "Next")
                                    .font(.headline)
                                    .foregroundColor(.blue)
                                    .padding()
                                    .frame(width: 200)
                                    .background(Color.white)
                                    .cornerRadius(15)
                            }
                            .padding(.top, 20)
                        }

                    case .finished:
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.white)

                        Text("Results")
                            .font(.title.bold())
                            .foregroundColor(.white)

                        VStack(spacing: 10) {
                            Text("Average: \(viewModel.averageTime)ms")
                                .font(.title2.bold())
                                .foregroundColor(.white)

                            Text("Best: \(viewModel.attempts.min() ?? 0)ms")
                                .font(.headline)
                                .foregroundColor(.yellow)

                            if viewModel.bestTime == viewModel.attempts.min() {
                                Text("New Record!")
                                    .font(.headline)
                                    .foregroundColor(.yellow)
                            }
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 15)
                                .fill(Color.white.opacity(0.2))
                        )

                        Button(action: { viewModel.startGame() }) {
                            Text("Play Again")
                                .font(.headline)
                                .foregroundColor(.blue)
                                .padding()
                                .frame(width: 200)
                                .background(Color.white)
                                .cornerRadius(15)
                        }
                        .padding(.top, 20)
                    }
                }

                Spacer()

                // Progress dots
                if viewModel.gameState != .ready && viewModel.gameState != .finished {
                    HStack(spacing: 8) {
                        ForEach(0..<viewModel.totalAttempts, id: \.self) { index in
                            Circle()
                                .fill(index < viewModel.currentAttempt ? Color.white : Color.white.opacity(0.3))
                                .frame(width: 10, height: 10)
                        }
                    }
                    .padding(.bottom, 30)
                }
            }
        }
        .navigationBarHidden(true)
    }

    var backgroundColor: Color {
        switch viewModel.gameState {
        case .ready, .finished:
            return .blue
        case .waiting:
            return .red
        case .go:
            return .green
        case .result:
            return viewModel.tooEarly ? .red : .blue
        }
    }

    var reactionRating: String {
        let time = viewModel.reactionTime
        switch time {
        case 0..<150: return "Amazing!"
        case 150..<200: return "Excellent!"
        case 200..<250: return "Great!"
        case 250..<300: return "Good"
        case 300..<350: return "Average"
        default: return "Keep practicing!"
        }
    }

    func handleTap() {
        switch viewModel.gameState {
        case .waiting, .go:
            viewModel.tap()
        default:
            break
        }
    }
}

#Preview {
    ReactionTimeGame()
}
