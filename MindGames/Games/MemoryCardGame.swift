import SwiftUI

struct Card: Identifiable {
    let id = UUID()
    let emoji: String
    var isFaceUp = false
    var isMatched = false
}

class MemoryCardViewModel: ObservableObject {
    @Published var cards: [Card] = []
    @Published var score = 0
    @Published var moves = 0
    @Published var gameWon = false

    private var firstSelectedIndex: Int?
    private var isProcessing = false

    let emojis = ["🐶", "🐱", "🐭", "🐹", "🐰", "🦊", "🐻", "🐼", "🐨", "🐯", "🦁", "🐮"]

    init() {
        startNewGame()
    }

    func startNewGame() {
        let selectedEmojis = Array(emojis.shuffled().prefix(8))
        var newCards = selectedEmojis.map { Card(emoji: $0) }
        newCards += selectedEmojis.map { Card(emoji: $0) }
        cards = newCards.shuffled()
        score = 0
        moves = 0
        gameWon = false
        firstSelectedIndex = nil
        isProcessing = false
    }

    func selectCard(at index: Int) {
        guard !isProcessing else { return }
        guard !cards[index].isFaceUp && !cards[index].isMatched else { return }

        cards[index].isFaceUp = true

        if let firstIndex = firstSelectedIndex {
            moves += 1
            isProcessing = true

            if cards[firstIndex].emoji == cards[index].emoji {
                // Match found
                cards[firstIndex].isMatched = true
                cards[index].isMatched = true
                score += 10
                firstSelectedIndex = nil
                isProcessing = false

                // Check for win
                if cards.allSatisfy({ $0.isMatched }) {
                    gameWon = true
                }
            } else {
                // No match
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    self.cards[firstIndex].isFaceUp = false
                    self.cards[index].isFaceUp = false
                    self.firstSelectedIndex = nil
                    self.isProcessing = false
                }
            }
        } else {
            firstSelectedIndex = index
        }
    }
}

struct MemoryCardGame: View {
    @StateObject private var viewModel = MemoryCardViewModel()
    @Environment(\.dismiss) private var dismiss

    let columns = [
        GridItem(.adaptive(minimum: 70), spacing: 10)
    ]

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

                    Text("Memory Cards")
                        .font(.title2.bold())

                    Spacer()

                    Button(action: { viewModel.startNewGame() }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
                .padding(.horizontal)

                // Score
                HStack(spacing: 30) {
                    VStack {
                        Text("Score")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.score)")
                            .font(.title2.bold())
                            .foregroundColor(.blue)
                    }

                    VStack {
                        Text("Moves")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.moves)")
                            .font(.title2.bold())
                            .foregroundColor(.orange)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color(.systemBackground))
                        .shadow(radius: 2)
                )

                // Cards Grid
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(Array(viewModel.cards.enumerated()), id: \.element.id) { index, card in
                        CardView(card: card)
                            .aspectRatio(1, contentMode: .fit)
                            .onTapGesture {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    viewModel.selectCard(at: index)
                                }
                            }
                    }
                }
                .padding()

                Spacer()
            }

            // Win overlay
            if viewModel.gameWon {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    Text("🎉")
                        .font(.system(size: 60))

                    Text("You Won!")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    Text("Score: \(viewModel.score)")
                        .font(.title2)
                        .foregroundColor(.white)

                    Text("Moves: \(viewModel.moves)")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.8))

                    Button(action: { viewModel.startNewGame() }) {
                        Text("Play Again")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.blue)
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
}

struct CardView: View {
    let card: Card

    var body: some View {
        ZStack {
            if card.isFaceUp || card.isMatched {
                RoundedRectangle(cornerRadius: 10)
                    .fill(card.isMatched ? Color.green.opacity(0.3) : Color.white)
                    .shadow(radius: 2)

                Text(card.emoji)
                    .font(.system(size: 40))
            } else {
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [.blue, .blue.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(radius: 2)

                Image(systemName: "questionmark")
                    .font(.title)
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .rotation3DEffect(
            .degrees(card.isFaceUp || card.isMatched ? 0 : 180),
            axis: (x: 0, y: 1, z: 0)
        )
    }
}

#Preview {
    MemoryCardGame()
}
