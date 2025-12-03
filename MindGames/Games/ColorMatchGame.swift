import SwiftUI

struct ColorItem: Identifiable {
    let id = UUID()
    let name: String
    let displayColor: Color
    let isMatch: Bool
}

class ColorMatchViewModel: ObservableObject {
    @Published var currentColor: ColorItem?
    @Published var score = 0
    @Published var highScore = 0
    @Published var timeRemaining = 30.0
    @Published var gameState: GameState = .ready
    @Published var streak = 0
    @Published var lastAnswer: Bool?

    private var timer: Timer?

    let colors: [(String, Color)] = [
        ("RED", .red),
        ("BLUE", .blue),
        ("GREEN", .green),
        ("YELLOW", .yellow),
        ("PURPLE", .purple),
        ("ORANGE", .orange),
        ("PINK", .pink)
    ]

    enum GameState {
        case ready
        case playing
        case gameOver
    }

    init() {
        highScore = UserDefaults.standard.integer(forKey: "ColorMatchHighScore")
    }

    func startGame() {
        score = 0
        timeRemaining = 30.0
        streak = 0
        gameState = .playing
        lastAnswer = nil
        generateNewColor()
        startTimer()
    }

    func generateNewColor() {
        let nameIndex = Int.random(in: 0..<colors.count)
        let colorIndex = Int.random(in: 0..<colors.count)

        let isMatch = Bool.random() ? (nameIndex == colorIndex) : (nameIndex == colorIndex)
        let actualColorIndex = isMatch ? nameIndex : colorIndex

        currentColor = ColorItem(
            name: colors[nameIndex].0,
            displayColor: colors[actualColorIndex].1,
            isMatch: nameIndex == actualColorIndex
        )
    }

    func answer(match: Bool) {
        guard gameState == .playing, let color = currentColor else { return }

        if (color.isMatch && match) || (!color.isMatch && !match) {
            // Correct
            streak += 1
            let bonus = min(streak, 5)
            score += 10 + (bonus * 2)
            lastAnswer = true
        } else {
            // Wrong
            streak = 0
            score = max(0, score - 5)
            lastAnswer = false
        }

        generateNewColor()

        // Reset feedback after brief display
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.lastAnswer = nil
        }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self else { return }

            if self.timeRemaining > 0 {
                self.timeRemaining -= 0.1
            } else {
                self.endGame()
            }
        }
    }

    func endGame() {
        timer?.invalidate()
        timer = nil
        gameState = .gameOver

        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: "ColorMatchHighScore")
        }
    }
}

struct ColorMatchGame: View {
    @StateObject private var viewModel = ColorMatchViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.1), value: viewModel.lastAnswer)

            VStack(spacing: 20) {
                // Header
                HStack {
                    Button(action: {
                        viewModel.endGame()
                        dismiss()
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }

                    Spacer()

                    Text("Color Match")
                        .font(.title2.bold())

                    Spacer()

                    Button(action: { viewModel.startGame() }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
                .padding(.horizontal)

                // Stats
                HStack(spacing: 20) {
                    VStack {
                        Text("Score")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.score)")
                            .font(.title2.bold())
                            .foregroundColor(.pink)
                    }

                    VStack {
                        Text("Best")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.highScore)")
                            .font(.title2.bold())
                            .foregroundColor(.orange)
                    }

                    VStack {
                        Text("Streak")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.streak)🔥")
                            .font(.title2.bold())
                            .foregroundColor(.red)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color(.systemBackground))
                        .shadow(radius: 2)
                )

                // Timer
                if viewModel.gameState == .playing {
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color.gray.opacity(0.3))
                            .frame(height: 10)

                        RoundedRectangle(cornerRadius: 5)
                            .fill(timerColor)
                            .frame(width: CGFloat(viewModel.timeRemaining / 30.0) * (UIScreen.main.bounds.width - 60), height: 10)
                    }
                    .padding(.horizontal, 30)
                }

                Spacer()

                // Color Display
                if let color = viewModel.currentColor {
                    VStack(spacing: 10) {
                        Text("Does the color match the word?")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Text(color.name)
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(color.displayColor)
                            .padding(40)
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(Color(.systemBackground))
                                    .shadow(radius: 5)
                            )
                    }
                }

                Spacer()

                // Answer Buttons
                if viewModel.gameState == .playing {
                    HStack(spacing: 30) {
                        Button(action: { viewModel.answer(match: true) }) {
                            VStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 50))
                                Text("MATCH")
                                    .font(.headline)
                            }
                            .foregroundColor(.white)
                            .frame(width: 130, height: 130)
                            .background(Color.green)
                            .cornerRadius(20)
                        }

                        Button(action: { viewModel.answer(match: false) }) {
                            VStack {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 50))
                                Text("NO MATCH")
                                    .font(.headline)
                            }
                            .foregroundColor(.white)
                            .frame(width: 130, height: 130)
                            .background(Color.red)
                            .cornerRadius(20)
                        }
                    }
                } else if viewModel.gameState == .ready {
                    Button(action: { viewModel.startGame() }) {
                        Text("Start Game")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.pink)
                            .cornerRadius(15)
                    }
                }

                Spacer()
            }

            // Game Over overlay
            if viewModel.gameState == .gameOver {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    Text("⏰")
                        .font(.system(size: 60))

                    Text("Time's Up!")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    Text("Score: \(viewModel.score)")
                        .font(.title2)
                        .foregroundColor(.white)

                    if viewModel.score >= viewModel.highScore && viewModel.score > 0 {
                        Text("New High Score!")
                            .font(.headline)
                            .foregroundColor(.yellow)
                    }

                    Button(action: { viewModel.startGame() }) {
                        Text("Play Again")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.pink)
                            .cornerRadius(15)
                    }
                }
                .padding(40)
                .background(
                    RoundedRectangle(cornerRadius: 25)
                        .fill(Color(.systemBackground).opacity(0.95))
                )
            }
        }
        .navigationBarHidden(true)
        .onDisappear {
            viewModel.endGame()
        }
    }

    var backgroundColor: Color {
        if let answer = viewModel.lastAnswer {
            return answer ? Color.green.opacity(0.2) : Color.red.opacity(0.2)
        }
        return Color(.systemGroupedBackground)
    }

    var timerColor: Color {
        if viewModel.timeRemaining > 15 {
            return .green
        } else if viewModel.timeRemaining > 5 {
            return .orange
        } else {
            return .red
        }
    }
}

#Preview {
    ColorMatchGame()
}
