import SwiftUI
import GoogleMobileAds

class MathSpeedViewModel: ObservableObject {
    @Published var num1 = 0
    @Published var num2 = 0
    @Published var operation = "+"
    @Published var answers: [Int] = []
    @Published var correctAnswer = 0
    @Published var score = 0
    @Published var highScore = 0
    @Published var timeRemaining = 60.0
    @Published var gameState: GameState = .ready
    @Published var streak = 0
    @Published var lastAnswerCorrect: Bool?
    @Published var questionsAnswered = 0

    private var timer: Timer?

    enum GameState {
        case ready
        case playing
        case gameOver
    }

    init() {
        highScore = UserDefaults.standard.integer(forKey: "MathSpeedHighScore")
    }

    func startGame() {
        score = 0
        streak = 0
        timeRemaining = 60.0
        questionsAnswered = 0
        gameState = .playing
        generateQuestion()
        startTimer()
    }

    func generateQuestion() {
        let operations = ["+", "-", "×"]
        operation = operations.randomElement()!

        switch operation {
        case "+":
            num1 = Int.random(in: 1...50)
            num2 = Int.random(in: 1...50)
            correctAnswer = num1 + num2
        case "-":
            num1 = Int.random(in: 10...99)
            num2 = Int.random(in: 1...num1)
            correctAnswer = num1 - num2
        case "×":
            num1 = Int.random(in: 2...12)
            num2 = Int.random(in: 2...12)
            correctAnswer = num1 * num2
        default:
            break
        }

        // Generate answer choices
        var choices = Set<Int>()
        choices.insert(correctAnswer)

        while choices.count < 4 {
            let offset = Int.random(in: -10...10)
            if offset != 0 {
                let wrongAnswer = correctAnswer + offset
                if wrongAnswer > 0 {
                    choices.insert(wrongAnswer)
                }
            }
        }

        answers = Array(choices).shuffled()
    }

    func selectAnswer(_ answer: Int) {
        guard gameState == .playing else { return }

        questionsAnswered += 1

        if answer == correctAnswer {
            streak += 1
            let bonus = min(streak, 5)
            score += 10 + (bonus * 2)
            lastAnswerCorrect = true

            if score > highScore {
                highScore = score
                UserDefaults.standard.set(highScore, forKey: "MathSpeedHighScore")
            }
        } else {
            streak = 0
            lastAnswerCorrect = false
        }

        // Reset feedback
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            self.lastAnswerCorrect = nil
        }

        generateQuestion()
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
        AdManager.shared.showInterstitialAd()
    }
}

struct MathSpeedGame: View {
    @StateObject private var viewModel = MathSpeedViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.15), value: viewModel.lastAnswerCorrect)

            VStack(spacing: 20) {
                // Header
                HStack {
                    Button(action: {
                        viewModel.endGame()
                        dismiss()
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .foregroundColor(.white)
                    }

                    Spacer()

                    Text("Math Speed")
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

                // Stats
                HStack(spacing: 20) {
                    VStack {
                        Text("Score")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                        Text("\(viewModel.score)")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                    }

                    VStack {
                        Text("Best")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                        Text("\(viewModel.highScore)")
                            .font(.title2.bold())
                            .foregroundColor(.yellow)
                    }

                    VStack {
                        Text("Streak")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                        Text("\(viewModel.streak)x")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color.white.opacity(0.2))
                )

                // Timer
                if viewModel.gameState == .playing {
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color.white.opacity(0.3))
                            .frame(height: 8)

                        RoundedRectangle(cornerRadius: 5)
                            .fill(timerColor)
                            .frame(width: CGFloat(viewModel.timeRemaining / 60.0) * (UIScreen.main.bounds.width - 60), height: 8)
                    }
                    .padding(.horizontal, 30)

                    Text("\(Int(viewModel.timeRemaining))s")
                        .font(.headline)
                        .foregroundColor(.white)
                }

                Spacer()

                if viewModel.gameState == .ready {
                    // Start Screen
                    VStack(spacing: 20) {
                        Image(systemName: "function")
                            .font(.system(size: 80))
                            .foregroundColor(.white)

                        Text("Solve as many problems as you can in 60 seconds!")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)

                        Button(action: { viewModel.startGame() }) {
                            Text("Start Game")
                                .font(.headline)
                                .foregroundColor(.purple)
                                .padding()
                                .frame(width: 200)
                                .background(Color.white)
                                .cornerRadius(15)
                        }
                    }
                } else if viewModel.gameState == .playing {
                    // Question
                    VStack(spacing: 30) {
                        Text("\(viewModel.num1) \(viewModel.operation) \(viewModel.num2) = ?")
                            .font(.system(size: 44, weight: .bold))
                            .foregroundColor(.white)

                        // Answer buttons
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                            ForEach(viewModel.answers, id: \.self) { answer in
                                Button(action: {
                                    viewModel.selectAnswer(answer)
                                }) {
                                    Text("\(answer)")
                                        .font(.title.bold())
                                        .foregroundColor(.purple)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 70)
                                        .background(Color.white)
                                        .cornerRadius(15)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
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

                    VStack(spacing: 10) {
                        Text("Score: \(viewModel.score)")
                            .font(.title2)
                            .foregroundColor(.white)

                        Text("Questions: \(viewModel.questionsAnswered)")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.8))
                    }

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
                            .background(Color.purple)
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
        if let correct = viewModel.lastAnswerCorrect {
            return correct ? Color.green : Color.red
        }
        return .purple
    }

    var timerColor: Color {
        if viewModel.timeRemaining > 30 {
            return .white
        } else if viewModel.timeRemaining > 10 {
            return .yellow
        } else {
            return .red
        }
    }
}

#Preview {
    MathSpeedGame()
}
