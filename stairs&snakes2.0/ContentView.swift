import SwiftUI

let availableColors: [(name: String, color: Color)] = [
    ("red", .red), ("blue", .blue), ("green", .green),
    ("orange", .orange), ("purple", .purple), ("pink", .pink)
]

func colorValue(_ name: String) -> Color {
    availableColors.first { $0.name == name }?.color ?? .gray
}

struct PlayerSetup: Identifiable {
    let id: Int
    var name: String
    var color: String
}

struct ContentView: View {
    @State private var model = GameModel()
    @State private var playerCount = 2
    @State private var players: [PlayerSetup] = (0..<6).map {
        PlayerSetup(id: $0, name: "", color: availableColors[$0].name)
    }
    @State private var showGame = false
    @State private var showHistory = false
    @State private var history: [GameResult] = []

    var body: some View {
        NavigationStack {
            List {
                Section(String(localized: "players_section")) {
                    Stepper("\(String(localized: "players_count")): \(playerCount)", value: $playerCount, in: 2...6)
                    ForEach(0..<playerCount, id: \.self) { i in
                        HStack {
                            Picker("", selection: $players[i].color) {
                                ForEach(availableColors, id: \.name) { c in
                                    Circle().fill(c.color).frame(width: 16, height: 16).tag(c.name)
                                }
                            }
                            .pickerStyle(.menu)
                            .frame(width: 44)
                            .overlay(Circle().fill(colorValue(players[i].color)).frame(width: 20, height: 20).allowsHitTesting(false))

                            TextField("\(String(localized: "player_prefix")) \(i + 1)", text: $players[i].name)
                        }
                    }
                }

                Section {
                    Button(String(localized: "start_game")) { startGame() }
                }

                Section(String(localized: "history_section")) {
                    if history.isEmpty {
                        Text(String(localized: "no_history")).foregroundColor(.secondary)
                    } else {
                        ForEach(history.prefix(5)) { r in
                            VStack(alignment: .leading) {
                                Text("🏆 \(r.winnerName)")
                                Text("\(r.playerCount) \(String(localized: "players_label")), \(r.turns) \(String(localized: "turns_label"))")
                                    .font(.caption).foregroundColor(.secondary)
                            }
                        }
                        if history.count > 5 {
                            Button(String(localized: "show_all")) { showHistory = true }
                        }
                    }
                }
            }
            .navigationTitle(String(localized: "app_title"))
            .onAppear { history = GameModel.loadHistory() }
            .navigationDestination(isPresented: $showGame) {
                GameView(model: model).onDisappear { history = GameModel.loadHistory() }
            }
            .sheet(isPresented: $showHistory) {
                NavigationStack {
                    List(history) { r in
                        VStack(alignment: .leading) {
                            Text("🏆 \(r.winnerName)")
                            Text("\(r.playerCount) \(String(localized: "players_label")), \(r.turns) \(String(localized: "turns_label")) — \(r.date.formatted(date: .abbreviated, time: .omitted))")
                                .font(.caption).foregroundColor(.secondary)
                        }
                    }
                    .navigationTitle(String(localized: "history_section"))
                    .toolbar { ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "done")) { showHistory = false }
                    }}
                }
            }
        }
    }

    func startGame() {
        let names = (0..<playerCount).map { i in
            players[i].name.trimmingCharacters(in: .whitespaces).isEmpty
                ? "\(String(localized: "player_prefix")) \(i + 1)"
                : players[i].name
        }
        let colors = (0..<playerCount).map { players[$0].color }
        model.setupGame(playerNames: names, playerColors: colors)
        showGame = true
    }
}

#Preview { ContentView() }
