import SwiftUI

class NumberMemoryViewModel: ObservableObject {
    @Published var currentNumber = ""
    @Published var userInput = ""
    @Published var level = 1
    @Published var score = 0
    @Published var highScore = 0
    @Published var gameState: GameState = .ready
    @Published var showingNumber = false

    enum GameState {
        case ready
        case showing
        case input
        case correct
        case wrong
        case gameOver
    }

    init() {
        highScore = UserDefaults.standard.integer(forKey: "NumberMemoryHighScore")
    }

    func startGame() {
        level = 1
        score = 0
        userInput = ""
        gameState = .showing
        generateNumber()
        showNumber()
    }

    func generateNumber() {
        let digits = level + 2 // Start with 3 digits
        currentNumber = String((0..<digits).map { _ in String(Int.random(in: 0...9)) }.joined())
    }

    func showNumber() {
        showingNumber = true
        gameState = .showing

        let displayTime = max(1.0, Double(level) * 0.5 + 1.0)

        DispatchQueue.main.asyncAfter(deadline: .now() + displayTime) {
            self.showingNumber = false
            self.gameState = .input
        }
    }

    func submitAnswer() {
        if userInput == currentNumber {
            // Correct
            score += level * 10
            level += 1
            gameState = .correct

            if score > highScore {
                highScore = score
                UserDefaults.standard.set(highScore, forKey: "NumberMemoryHighScore")
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.userInput = ""
                self.generateNumber()
                self.showNumber()
            }
        } else {
            // Wrong
            gameState = .wrong
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self.gameState = .gameOver
            }
        }
    }

    func addDigit(_ digit: String) {
        guard gameState == .input else { return }
        if userInput.count < currentNumber.count {
            userInput += digit
        }
    }

    func deleteDigit() {
        guard gameState == .input, !userInput.isEmpty else { return }
        userInput.removeLast()
    }
}

struct NumberMemoryGame: View {
    @StateObject private var viewModel = NumberMemoryViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }

                    Spacer()

                    Text("Number Memory")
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
                HStack(spacing: 30) {
                    VStack {
                        Text("Score")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.score)")
                            .font(.title2.bold())
                            .foregroundColor(.red)
                    }

                    VStack {
                        Text("Level")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.level)")
                            .font(.title2.bold())
                            .foregroundColor(.blue)
                    }

                    VStack {
                        Text("Digits")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.level + 2)")
                            .font(.title2.bold())
                            .foregroundColor(.green)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color(.systemBackground))
                        .shadow(radius: 2)
                )

                Spacer()

                // Status
                Text(statusText)
                    .font(.headline)
                    .foregroundColor(statusColor)
                    .animation(.easeInOut, value: viewModel.gameState)

                // Number Display
                ZStack {
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color(.systemBackground))
                        .frame(height: 100)
                        .shadow(radius: 3)

                    if viewModel.showingNumber {
                        Text(viewModel.currentNumber)
                            .font(.system(size: 40, weight: .bold, design: .monospaced))
                            .foregroundColor(.primary)
                            .tracking(8)
                    } else if viewModel.gameState == .input {
                        Text(viewModel.userInput.isEmpty ? "Enter number" : viewModel.userInput)
                            .font(.system(size: 36, weight: .bold, design: .monospaced))
                            .foregroundColor(viewModel.userInput.isEmpty ? .secondary : .primary)
                            .tracking(6)
                    } else if viewModel.gameState == .correct {
                        Text("✓ \(viewModel.currentNumber)")
                            .font(.system(size: 36, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)
                    } else if viewModel.gameState == .wrong {
                        VStack(spacing: 4) {
                            Text("✗ \(viewModel.userInput)")
                                .font(.system(size: 28, weight: .bold, design: .monospaced))
                                .foregroundColor(.red)
                            Text("Answer: \(viewModel.currentNumber)")
                                .font(.system(size: 20, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.horizontal)

                // Number Pad
                if viewModel.gameState == .input {
                    VStack(spacing: 12) {
                        ForEach(0..<3) { row in
                            HStack(spacing: 12) {
                                ForEach(1...3, id: \.self) { col in
                                    let number = row * 3 + col
                                    NumberButton(digit: "\(number)") {
                                        viewModel.addDigit("\(number)")
                                    }
                                }
                            }
                        }

                        HStack(spacing: 12) {
                            NumberButton(digit: "⌫", color: .orange) {
                                viewModel.deleteDigit()
                            }

                            NumberButton(digit: "0") {
                                viewModel.addDigit("0")
                            }

                            NumberButton(digit: "✓", color: .green) {
                                viewModel.submitAnswer()
                            }
                        }
                    }
                    .padding()
                } else if viewModel.gameState == .ready {
                    Button(action: { viewModel.startGame() }) {
                        Text("Start Game")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.red)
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
                    Text("🧠")
                        .font(.system(size: 60))

                    Text("Game Over!")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    Text("Score: \(viewModel.score)")
                        .font(.title2)
                        .foregroundColor(.white)

                    Text("Level Reached: \(viewModel.level)")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.8))

                    Text("Max Digits: \(viewModel.level + 2)")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))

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
                            .background(Color.red)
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
    }

    var statusText: String {
        switch viewModel.gameState {
        case .ready:
            return "Press Start to begin"
        case .showing:
            return "Memorize the number!"
        case .input:
            return "Enter the number"
        case .correct:
            return "Correct! 🎉"
        case .wrong:
            return "Wrong!"
        case .gameOver:
            return "Game Over"
        }
    }

    var statusColor: Color {
        switch viewModel.gameState {
        case .correct: return .green
        case .wrong, .gameOver: return .red
        default: return .secondary
        }
    }
}

struct NumberButton: View {
    let digit: String
    var color: Color = .blue
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(digit)
                .font(.title)
                .fontWeight(.semibold)
                .foregroundColor(.white)
                .frame(width: 70, height: 55)
                .background(color)
                .cornerRadius(10)
        }
    }
}

#Preview {
    NumberMemoryGame()
}
