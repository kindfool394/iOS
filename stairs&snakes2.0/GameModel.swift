import Foundation
import Observation

// MARK: - Models

struct Player: Identifiable, Codable {
    let id: Int
    var name: String
    var position: Int = 0
    var color: String
}

struct GameResult: Identifiable, Codable {
    let id: UUID
    let date: Date
    let winnerName: String
    let playerCount: Int
    let turns: Int
}

struct BoardCell {
    let number: Int
    var destination: Int?
    var isStair: Bool { (destination ?? 0) > number }
    var isSnake: Bool { (destination ?? 0) < number }
}

// MARK: - Game Model

@Observable
class GameModel {
    var players: [Player] = []
    var board: [BoardCell] = []
    var currentPlayerIndex: Int = 0
    var lastDiceValue: Int = 0
    var gameOver: Bool = false
    var winner: Player? = nil
    var turnCount: Int = 0
    var message: String = ""

    let boardSize = 100
    let playerColors = ["red", "blue", "green", "orange", "purple", "pink"]

    // MARK: - Setup

    func setupGame(playerNames: [String], playerColors colors: [String] = []) {
        board = generateBoard()
        players = playerNames.enumerated().map { i, name in
            let color = i < colors.count ? colors[i] : playerColors[i % playerColors.count]
            return Player(id: i, name: name, position: 0, color: color)
        }
        currentPlayerIndex = 0
        lastDiceValue = 0
        gameOver = false
        winner = nil
        turnCount = 0
        message = ""
    }

    func generateBoard() -> [BoardCell] {
        var cells = (1...boardSize).map { BoardCell(number: $0) }
        var used = Set<Int>()

        func place(isStair: Bool) {
            let count = Int.random(in: 6...8)
            var placed = 0
            while placed < count {
                let from: Int
                let to: Int
                if isStair {
                    from = Int.random(in: 2...90)
                    to = from + Int.random(in: 5...20)
                    guard to <= 99 else { continue }
                } else {
                    from = Int.random(in: 10...99)
                    to = from - Int.random(in: 5...20)
                    guard to >= 1 else { continue }
                }
                guard !used.contains(from), !used.contains(to) else { continue }
                cells[from - 1] = BoardCell(number: from, destination: to)
                used.insert(from); used.insert(to)
                placed += 1
            }
        }

        place(isStair: true)
        place(isStair: false)
        return cells
    }

    // MARK: - Gameplay

    func rollDice() {
        guard !gameOver else { return }
        let dice = Int.random(in: 1...6)
        lastDiceValue = dice
        turnCount += 1

        var player = players[currentPlayerIndex]
        let newPos = min(player.position + dice, boardSize)

        if newPos == boardSize {
            player.position = boardSize
            players[currentPlayerIndex] = player
            gameOver = true
            winner = player
            saveResult(winner: player)
            message = String(format: String(localized: "wins"), player.name)
            return
        }

        let cell = board[newPos - 1]
        if let dest = cell.destination {
            player.position = dest
            if cell.isStair {
                message = String(format: String(localized: "stair_msg"), player.name, newPos, dest)
            } else {
                message = String(format: String(localized: "snake_msg"), player.name, newPos, dest)
            }
        } else {
            player.position = newPos
            message = String(format: String(localized: "moved_msg"), player.name, newPos)
        }

        players[currentPlayerIndex] = player
        currentPlayerIndex = (currentPlayerIndex + 1) % players.count
    }

    // MARK: - Persistence

    func saveResult(winner: Player) {
        let result = GameResult(id: UUID(), date: Date(), winnerName: winner.name,
                                playerCount: players.count, turns: turnCount)
        var history = loadHistory()
        history.insert(result, at: 0)
        if history.count > 20 { history = Array(history.prefix(20)) }
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: "gameHistory")
        }
    }

    static func loadHistory() -> [GameResult] {
        guard let data = UserDefaults.standard.data(forKey: "gameHistory"),
              let history = try? JSONDecoder().decode([GameResult].self, from: data) else { return [] }
        return history
    }

    func loadHistory() -> [GameResult] { GameModel.loadHistory() }
}
