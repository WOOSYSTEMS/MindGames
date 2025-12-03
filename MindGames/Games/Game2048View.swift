import SwiftUI

class Game2048ViewModel: ObservableObject {
    @Published var grid: [[Int]] = Array(repeating: Array(repeating: 0, count: 4), count: 4)
    @Published var score = 0
    @Published var highScore = 0
    @Published var gameOver = false
    @Published var won = false

    init() {
        highScore = UserDefaults.standard.integer(forKey: "2048HighScore")
        startNewGame()
    }

    func startNewGame() {
        grid = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        score = 0
        gameOver = false
        won = false
        addRandomTile()
        addRandomTile()
    }

    func addRandomTile() {
        var emptyCells: [(Int, Int)] = []
        for row in 0..<4 {
            for col in 0..<4 {
                if grid[row][col] == 0 {
                    emptyCells.append((row, col))
                }
            }
        }

        if let cell = emptyCells.randomElement() {
            grid[cell.0][cell.1] = Bool.random() ? 2 : (Bool.random() ? 2 : 4)
        }
    }

    func move(_ direction: Direction) {
        let oldGrid = grid
        var moved = false

        switch direction {
        case .up:
            moved = moveUp()
        case .down:
            moved = moveDown()
        case .left:
            moved = moveLeft()
        case .right:
            moved = moveRight()
        }

        if grid != oldGrid {
            addRandomTile()
            updateHighScore()

            if !canMove() {
                gameOver = true
            }
        }
    }

    private func moveLeft() -> Bool {
        var moved = false
        for row in 0..<4 {
            var newRow = grid[row].filter { $0 != 0 }

            var i = 0
            while i < newRow.count - 1 {
                if newRow[i] == newRow[i + 1] {
                    newRow[i] *= 2
                    score += newRow[i]
                    if newRow[i] == 2048 { won = true }
                    newRow.remove(at: i + 1)
                }
                i += 1
            }

            while newRow.count < 4 {
                newRow.append(0)
            }

            if grid[row] != newRow {
                moved = true
            }
            grid[row] = newRow
        }
        return moved
    }

    private func moveRight() -> Bool {
        var moved = false
        for row in 0..<4 {
            var newRow = grid[row].filter { $0 != 0 }

            var i = newRow.count - 1
            while i > 0 {
                if newRow[i] == newRow[i - 1] {
                    newRow[i] *= 2
                    score += newRow[i]
                    if newRow[i] == 2048 { won = true }
                    newRow.remove(at: i - 1)
                    i -= 1
                }
                i -= 1
            }

            while newRow.count < 4 {
                newRow.insert(0, at: 0)
            }

            if grid[row] != newRow {
                moved = true
            }
            grid[row] = newRow
        }
        return moved
    }

    private func moveUp() -> Bool {
        transpose()
        let moved = moveLeft()
        transpose()
        return moved
    }

    private func moveDown() -> Bool {
        transpose()
        let moved = moveRight()
        transpose()
        return moved
    }

    private func transpose() {
        var newGrid = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        for row in 0..<4 {
            for col in 0..<4 {
                newGrid[col][row] = grid[row][col]
            }
        }
        grid = newGrid
    }

    private func canMove() -> Bool {
        // Check for empty cells
        for row in 0..<4 {
            for col in 0..<4 {
                if grid[row][col] == 0 {
                    return true
                }
            }
        }

        // Check for possible merges
        for row in 0..<4 {
            for col in 0..<4 {
                let current = grid[row][col]
                if row < 3 && grid[row + 1][col] == current {
                    return true
                }
                if col < 3 && grid[row][col + 1] == current {
                    return true
                }
            }
        }

        return false
    }

    private func updateHighScore() {
        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: "2048HighScore")
        }
    }

    enum Direction {
        case up, down, left, right
    }
}

struct Game2048View: View {
    @StateObject private var viewModel = Game2048ViewModel()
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

                    Text("2048")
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
                            .foregroundColor(.orange)
                    }

                    VStack {
                        Text("Best")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.highScore)")
                            .font(.title2.bold())
                            .foregroundColor(.purple)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color(.systemBackground))
                        .shadow(radius: 2)
                )

                // Game Board
                VStack(spacing: 8) {
                    ForEach(0..<4, id: \.self) { row in
                        HStack(spacing: 8) {
                            ForEach(0..<4, id: \.self) { col in
                                TileView(value: viewModel.grid[row][col])
                            }
                        }
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(red: 0.73, green: 0.68, blue: 0.63))
                )
                .gesture(
                    DragGesture(minimumDistance: 20)
                        .onEnded { value in
                            let horizontal = value.translation.width
                            let vertical = value.translation.height

                            if abs(horizontal) > abs(vertical) {
                                if horizontal > 0 {
                                    withAnimation(.easeInOut(duration: 0.15)) {
                                        viewModel.move(.right)
                                    }
                                } else {
                                    withAnimation(.easeInOut(duration: 0.15)) {
                                        viewModel.move(.left)
                                    }
                                }
                            } else {
                                if vertical > 0 {
                                    withAnimation(.easeInOut(duration: 0.15)) {
                                        viewModel.move(.down)
                                    }
                                } else {
                                    withAnimation(.easeInOut(duration: 0.15)) {
                                        viewModel.move(.up)
                                    }
                                }
                            }
                        }
                )

                Text("Swipe to move tiles")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()
            }

            // Game Over / Win overlay
            if viewModel.gameOver || viewModel.won {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    Text(viewModel.won ? "🎉" : "😔")
                        .font(.system(size: 60))

                    Text(viewModel.won ? "You Won!" : "Game Over!")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    Text("Score: \(viewModel.score)")
                        .font(.title2)
                        .foregroundColor(.white)

                    Button(action: { viewModel.startNewGame() }) {
                        Text(viewModel.won ? "Continue" : "Try Again")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.orange)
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

struct TileView: View {
    let value: Int

    var backgroundColor: Color {
        switch value {
        case 0: return Color(red: 0.80, green: 0.76, blue: 0.71)
        case 2: return Color(red: 0.93, green: 0.89, blue: 0.85)
        case 4: return Color(red: 0.93, green: 0.88, blue: 0.78)
        case 8: return Color(red: 0.95, green: 0.69, blue: 0.47)
        case 16: return Color(red: 0.96, green: 0.58, blue: 0.39)
        case 32: return Color(red: 0.96, green: 0.49, blue: 0.37)
        case 64: return Color(red: 0.96, green: 0.37, blue: 0.23)
        case 128: return Color(red: 0.93, green: 0.81, blue: 0.45)
        case 256: return Color(red: 0.93, green: 0.80, blue: 0.38)
        case 512: return Color(red: 0.93, green: 0.78, blue: 0.31)
        case 1024: return Color(red: 0.93, green: 0.76, blue: 0.25)
        case 2048: return Color(red: 0.93, green: 0.75, blue: 0.18)
        default: return Color(red: 0.24, green: 0.23, blue: 0.20)
        }
    }

    var textColor: Color {
        value <= 4 ? Color(red: 0.47, green: 0.43, blue: 0.40) : .white
    }

    var fontSize: CGFloat {
        switch value {
        case 0..<100: return 32
        case 100..<1000: return 26
        default: return 20
        }
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(backgroundColor)
                .frame(width: 75, height: 75)

            if value != 0 {
                Text("\(value)")
                    .font(.system(size: fontSize, weight: .bold))
                    .foregroundColor(textColor)
            }
        }
    }
}

#Preview {
    Game2048View()
}
