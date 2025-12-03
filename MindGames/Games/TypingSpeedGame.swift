import SwiftUI
import GoogleMobileAds

class TypingSpeedViewModel: ObservableObject {
    @Published var currentWord = ""
    @Published var userInput = ""
    @Published var score = 0
    @Published var highScore = 0
    @Published var timeRemaining = 60.0
    @Published var gameState: GameState = .ready
    @Published var wordsTyped = 0
    @Published var correctChars = 0
    @Published var totalChars = 0
    @Published var lastWordCorrect: Bool?

    private var timer: Timer?

    let words = [
        "apple", "brain", "cloud", "dream", "earth", "flame", "grape", "heart",
        "image", "juice", "knife", "lemon", "magic", "night", "ocean", "piano",
        "queen", "river", "storm", "tiger", "ultra", "vivid", "water", "xerox",
        "youth", "zebra", "swift", "metal", "light", "stone", "world", "music",
        "dance", "happy", "smile", "think", "dream", "focus", "power", "speed",
        "quick", "smart", "brain", "sharp", "agile", "alert", "rapid", "flash",
        "boost", "level", "score", "point", "match", "skill", "train", "learn",
        "game", "play", "type", "word", "test", "fast", "slow", "time"
    ]

    enum GameState {
        case ready
        case playing
        case gameOver
    }

    init() {
        highScore = UserDefaults.standard.integer(forKey: "TypingSpeedHighScore")
    }

    func startGame() {
        score = 0
        wordsTyped = 0
        correctChars = 0
        totalChars = 0
        timeRemaining = 60.0
        userInput = ""
        gameState = .playing
        nextWord()
        startTimer()
    }

    func nextWord() {
        currentWord = words.randomElement() ?? "swift"
    }

    func checkWord() {
        totalChars += currentWord.count

        if userInput.lowercased().trimmingCharacters(in: .whitespaces) == currentWord.lowercased() {
            // Correct!
            wordsTyped += 1
            correctChars += currentWord.count
            score += currentWord.count * 10
            lastWordCorrect = true

            if score > highScore {
                highScore = score
                UserDefaults.standard.set(highScore, forKey: "TypingSpeedHighScore")
            }
        } else {
            lastWordCorrect = false
        }

        userInput = ""
        nextWord()

        // Reset feedback
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.lastWordCorrect = nil
        }
    }

    func skipWord() {
        totalChars += currentWord.count
        userInput = ""
        nextWord()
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

    var wpm: Int {
        // Words per minute calculation
        let minutes = (60.0 - timeRemaining) / 60.0
        guard minutes > 0 else { return 0 }
        return Int(Double(wordsTyped) / minutes)
    }

    var accuracy: Int {
        guard totalChars > 0 else { return 100 }
        return Int((Double(correctChars) / Double(totalChars)) * 100)
    }
}

struct TypingSpeedGame: View {
    @StateObject private var viewModel = TypingSpeedViewModel()
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isInputFocused: Bool

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.2), value: viewModel.lastWordCorrect)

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

                    Text("Typing Speed")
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
                        Text("WPM")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                        Text("\(viewModel.wpm)")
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
                        Image(systemName: "keyboard")
                            .font(.system(size: 80))
                            .foregroundColor(.white)

                        Text("Type the words as fast as you can!")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)

                        Button(action: {
                            viewModel.startGame()
                            isInputFocused = true
                        }) {
                            Text("Start Game")
                                .font(.headline)
                                .foregroundColor(.teal)
                                .padding()
                                .frame(width: 200)
                                .background(Color.white)
                                .cornerRadius(15)
                        }
                    }
                } else if viewModel.gameState == .playing {
                    VStack(spacing: 30) {
                        // Word to type
                        Text(viewModel.currentWord)
                            .font(.system(size: 48, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)

                        // Input field
                        TextField("Type here...", text: $viewModel.userInput)
                            .font(.title2)
                            .multilineTextAlignment(.center)
                            .padding()
                            .background(Color.white)
                            .cornerRadius(15)
                            .padding(.horizontal, 40)
                            .focused($isInputFocused)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .onSubmit {
                                viewModel.checkWord()
                                isInputFocused = true
                            }

                        // Skip button
                        Button(action: { viewModel.skipWord() }) {
                            Text("Skip")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.7))
                        }

                        Text("Words: \(viewModel.wordsTyped)")
                            .foregroundColor(.white.opacity(0.8))
                    }
                }

                Spacer()
            }

            // Game Over overlay
            if viewModel.gameState == .gameOver {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    Text("⌨️")
                        .font(.system(size: 60))

                    Text("Time's Up!")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    VStack(spacing: 10) {
                        Text("Score: \(viewModel.score)")
                            .font(.title2)
                            .foregroundColor(.white)

                        Text("Words Typed: \(viewModel.wordsTyped)")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.8))

                        Text("WPM: \(viewModel.wpm) | Accuracy: \(viewModel.accuracy)%")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.8))
                    }

                    if viewModel.score >= viewModel.highScore && viewModel.score > 0 {
                        Text("New High Score!")
                            .font(.headline)
                            .foregroundColor(.yellow)
                    }

                    Button(action: {
                        viewModel.startGame()
                        isInputFocused = true
                    }) {
                        Text("Play Again")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.teal)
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
        if let correct = viewModel.lastWordCorrect {
            return correct ? Color.green : Color.red
        }
        return .teal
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
    TypingSpeedGame()
}
