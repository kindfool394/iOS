import SwiftUI

struct GameView: View {
    @Bindable var model: GameModel
    @Environment(\.dismiss) var dismiss
    let cols = 10
    let rows = 10

    var body: some View {
        VStack(spacing: 6) {
            // Players
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(model.players) { p in
                        let isActive = !model.gameOver && model.players[model.currentPlayerIndex].id == p.id
                        HStack(spacing: 4) {
                            Circle().fill(colorFor(p.color)).frame(width: 10, height: 10)
                            Text(p.name).font(.caption)
                            Text("\(p.position)").font(.caption).foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(isActive ? Color.yellow.opacity(0.3) : Color(.systemGray6))
                        .cornerRadius(6)
                    }
                }
                .padding(.horizontal)
            }

            // Board
            GeometryReader { geo in
                let size = min(geo.size.width, geo.size.height)
                let cell = size / CGFloat(cols)
                ZStack {
                    BoardGrid(board: model.board, cellSize: cell, cols: cols)
                    SnakesAndStairs(board: model.board, cellSize: cell, cols: cols, rows: rows)
                    PlayersOnBoard(players: model.players, cellSize: cell, cols: cols, rows: rows)
                }
                .frame(width: size, height: size)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .aspectRatio(1, contentMode: .fit)
            .padding(.horizontal, 4)

            // Message
            Text(model.message.isEmpty ? " " : model.message)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .frame(minHeight: 28)

            // Dice + button
            HStack(spacing: 16) {
                Text(model.lastDiceValue > 0 ? diceFace(model.lastDiceValue) : "?")
                    .font(.system(size: 40))

                if !model.gameOver {
                    Button(String(localized: "roll")) {
                        withAnimation { model.rollDice() }
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button(String(localized: "new_game")) { dismiss() }
                        .buttonStyle(.bordered)
                }
            }
            .padding(.bottom, 8)
        }
        .navigationTitle(String(localized: "game_title"))
        .navigationBarTitleDisplayMode(.inline)
    }

    func diceFace(_ v: Int) -> String {
        ["⚀","⚁","⚂","⚃","⚄","⚅"][v - 1]
    }

    func colorFor(_ name: String) -> Color { colorValue(name) }
}

// MARK: - Board Grid

struct BoardGrid: View {
    let board: [BoardCell]
    let cellSize: CGFloat
    let cols: Int

    var body: some View {
        Canvas { ctx, _ in
            let rows = board.count / cols
            for row in 0..<rows {
                for col in 0..<cols {
                    let num = cellNumber(row: row, col: col, rows: rows, cols: cols)
                    let cell = board[num - 1]
                    let rect = CGRect(x: CGFloat(col) * cellSize, y: CGFloat(row) * cellSize,
                                      width: cellSize, height: cellSize)
                    let bg: Color = cell.isStair ? .green.opacity(0.2) :
                                    cell.isSnake ? .red.opacity(0.2) :
                                    (num % 2 == 0 ? Color(.systemGray6) : Color(.systemBackground))
                    ctx.fill(Path(rect), with: .color(bg))
                    ctx.stroke(Path(rect), with: .color(.gray.opacity(0.25)), lineWidth: 0.5)
                    ctx.draw(
                        Text("\(num)").font(.system(size: cellSize * 0.27)).foregroundColor(.secondary),
                        at: CGPoint(x: rect.midX, y: rect.midY)
                    )
                }
            }
        }
    }
}

// MARK: - Lines

struct SnakesAndStairs: View {
    let board: [BoardCell]
    let cellSize: CGFloat
    let cols: Int
    let rows: Int

    var body: some View {
        Canvas { ctx, _ in
            for cell in board where cell.destination != nil {
                guard let dest = cell.destination else { continue }
                var path = Path()
                path.move(to: center(for: cell.number))
                path.addLine(to: center(for: dest))
                ctx.stroke(path, with: .color((cell.isStair ? Color.green : Color.red).opacity(0.6)),
                           style: StrokeStyle(lineWidth: cellSize * 0.1, lineCap: .round))
            }
        }
    }

    func center(for num: Int) -> CGPoint {
        let row = (num - 1) / cols
        let col = row % 2 == 0 ? (num - 1) % cols : cols - 1 - (num - 1) % cols
        return CGPoint(x: CGFloat(col) * cellSize + cellSize / 2,
                       y: CGFloat(rows - 1 - row) * cellSize + cellSize / 2)
    }
}

// MARK: - Players

struct PlayersOnBoard: View {
    let players: [Player]
    let cellSize: CGFloat
    let cols: Int
    let rows: Int

    var body: some View {
        ForEach(players) { player in
            if player.position > 0 {
                Circle()
                    .fill(colorValue(player.color))
                    .frame(width: cellSize * 0.35, height: cellSize * 0.35)
                    .overlay(Circle().stroke(Color.white, lineWidth: 1))
                    .position(pos(player))
                    .animation(.easeInOut(duration: 0.3), value: player.position)
            }
        }
    }

    func pos(_ player: Player) -> CGPoint {
        let num = player.position
        let row = (num - 1) / cols
        let col = row % 2 == 0 ? (num - 1) % cols : cols - 1 - (num - 1) % cols
        let offset = CGFloat(player.id) * cellSize * 0.1 - CGFloat(players.count - 1) * cellSize * 0.05
        return CGPoint(x: CGFloat(col) * cellSize + cellSize / 2 + offset,
                       y: CGFloat(rows - 1 - row) * cellSize + cellSize / 2)
    }
}

// MARK: - Helper

func cellNumber(row: Int, col: Int, rows: Int, cols: Int) -> Int {
    let boardRow = rows - 1 - row
    let actualCol = boardRow % 2 == 0 ? col : (cols - 1 - col)
    return boardRow * cols + actualCol + 1
}
