//
//  Animation.swift
//  SnakeUI
//
//  Created by MacBook on 16.11.2025.
//
import SwiftUI

struct GameView: View {
    let playersCount: Int
    
    @State private var totalCells: Int
    @State private var playerPositions: [Int]
    
    @State private var currentPlayer = 0
    @State private var lastRoll = 1
    
    @State private var jumps: [Int: Int] = [:]          // змеи и лестницы
    
    // Анимация кубика
    @State private var isRolling = false
    @State private var animatedRoll = 1
    
    // Ожидание подтверждения клетки
    @State private var isAwaitingJumpConfirmation = false
    @State private var pendingJumpFrom: Int? = nil      // клетка, с которой ждём эффект
    
    @State private var showWinnerAlert = false
    @State private var winnerPlayerIndex: Int? = nil
    
    @State private var showWinnerOverlay = false

    init(playersCount: Int) {
        self.playersCount = playersCount
        
        let initialTotalCells = Int.random(in: 16...30)
        
        _totalCells = State(initialValue: initialTotalCells)
        _playerPositions = State(initialValue: Array(repeating: 1, count: playersCount))
        _jumps = State(initialValue: GameView.generateJumps(totalCells: initialTotalCells))
    }
    
    var body: some View {
        ZStack {
            // ОСНОВНОЙ ЭКРАН ИГРЫ
            VStack(spacing: 16) {
                // ТЕКСТ "Ход игрока"
                HStack(spacing: 6) {
                    Text(NSLocalizedString("current_player_title", comment: ""))
                    playerCircleText(currentPlayer)     // цветной кружок игрока
                }
                .font(.title2)
                
                // КУБИК
                VStack(spacing: 4) {
                    Text(NSLocalizedString("last_roll_title", comment: ""))
                        .font(.headline)
                    
                    Text(diceEmoji(for: isRolling ? animatedRoll : lastRoll))
                        .font(.system(size: 60))
                        .rotationEffect(isRolling ? Angle(degrees: 20) : .zero)
                        .scaleEffect(isRolling ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 0.15), value: isRolling)
                }
                
                // ИГРОВОЕ ПОЛЕ
                boardView
                
                // ПОДТВЕРЖДЕНИЕ ЭФФЕКТА КЛЕТКИ
                if isAwaitingJumpConfirmation,
                   let from = pendingJumpFrom,
                   let target = jumps[from] {
                    
                    let delta = target - from
                    
                    VStack(spacing: 8) {
                        Text(NSLocalizedString("cell_effect_title", comment: ""))
                            .font(.headline)
                        
                        Text(
                            delta > 0
                            ? String(format: NSLocalizedString("cell_effect_ladder_format", comment: ""), abs(delta))
                            : String(format: NSLocalizedString("cell_effect_snake_format", comment: ""), abs(delta))
                        )
                        
                        Button(action: confirmCellEffect) {
                            Text(NSLocalizedString("confirm_cell_effect_button_title", comment: ""))
                                .padding()
                                .background(Color.green.opacity(0.8))
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                    }
                    .padding()
                    .background(Color.yellow.opacity(0.2))
                    .cornerRadius(12)
                }
                
                // КНОПКИ
                HStack {
                    Button(action: rollDiceAnimated) {
                        Text(isRolling
                             ? NSLocalizedString("rolling_button_title", comment: "")
                             : NSLocalizedString("roll_dice_button_title", comment: ""))
                            .font(.title3)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(isRolling || isAwaitingJumpConfirmation
                                        ? Color.gray.opacity(0.6)
                                        : Color.blue.opacity(0.85))
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(isRolling || isAwaitingJumpConfirmation)
                    
                    Button(action: resetGame) {
                        Text(NSLocalizedString("new_game_button_title", comment: ""))
                            .padding()
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(10)
                    }
                }
            }
            .padding()
            .blur(radius: showWinnerOverlay ? 3 : 0)   // БЛЮР ПРИ ПОБЕДИТЕЛЕ
            
            
            // ОКНО ПОБЕДИТЕЛЯ — САМОЕ ВЕРХНЕЕ
            if showWinnerOverlay, let winner = winnerPlayerIndex {
                winnerOverlay(player: winner)
            }
        }
    }

    
    // MARK: - Игровое поле
    var boardView: some View {
        let columns = calculateColumns(for: totalCells)
        
        return LazyVGrid(columns: columns, spacing: 4) {
            ForEach((1...totalCells).reversed(), id: \.self) { cell in
                ZStack {
                    Rectangle()
                        .fill(Color.gray.opacity(0.15))
                        .frame(height: 50)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(borderColor(for: cell), lineWidth: jumps[cell] == nil ? 0 : 2)
                        )
                    
                    VStack(spacing: 4) {
                        Text("\(cell)")
                            .font(.caption2)
                            .foregroundColor(.black)
                        
                        if let delta = jumpDelta(for: cell) {
                            HStack(spacing: 2) {
                                Text(delta > 0 ? "↑" : "↓")
                                Text("\(delta)")
                            }
                            .font(.caption)
                        }
                        
                        HStack(spacing: 2) {
                            ForEach(0..<playersCount, id: \.self) { player in
                                if playerPositions[player] == cell {
                                    Circle()
                                        .fill(playerColor(player))
                                        .frame(width: 12, height: 12)
                                }
                            }
                        }
                    }
                }
            }
        }
        .animation(.default, value: playerPositions)
    }
    
    // MARK: - Кубик с анимацией
    func rollDiceAnimated() {
        guard !isRolling, !isAwaitingJumpConfirmation else { return }
        
        isRolling = true
        
        let totalTicks = 12
        var currentTick = 0
        
        let timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { t in
            currentTick += 1
            animatedRoll = Int.random(in: 1...6)
            
            if currentTick >= totalTicks {
                t.invalidate()
                
                let finalRoll = Int.random(in: 1...6)
                animatedRoll = finalRoll
                lastRoll = finalRoll
                
                applyRoll(finalRoll)
                
                isRolling = false
            }
        }

        RunLoop.current.add(timer, forMode: .common)
    }
    
    // MARK: - Логика хода с ожиданием подтверждения
    func applyRoll(_ value: Int) {
        var newPosition = playerPositions[currentPlayer] + value
        if newPosition > totalCells { newPosition = totalCells }
        
        // если на новой клетке есть змея/лестница — становимся на ней
        if jumps[newPosition] != nil {
            playerPositions[currentPlayer] = newPosition
            pendingJumpFrom = newPosition
            isAwaitingJumpConfirmation = true
        } else {
            // обычный ход
            playerPositions[currentPlayer] = newPosition
            checkWinAndNextTurn(from: newPosition)
        }
    }
    
    func confirmCellEffect() {
        guard let from = pendingJumpFrom,
              let target = jumps[from] else { return }
        
        playerPositions[currentPlayer] = target
        
        pendingJumpFrom = nil
        isAwaitingJumpConfirmation = false
        
        checkWinAndNextTurn(from: target)
    }
    
    func checkWinAndNextTurn(from position: Int) {
        if position == totalCells {
            winnerPlayerIndex = currentPlayer
            showWinnerOverlay = true
        } else {
            currentPlayer = (currentPlayer + 1) % playersCount
        }
    }
    
    func resetGame() {
        let newTotal = Int.random(in: 16...30)
        totalCells = newTotal
        
        playerPositions = Array(repeating: 1, count: playersCount)
        currentPlayer = 0
        lastRoll = 1
        pendingJumpFrom = nil
        isAwaitingJumpConfirmation = false
        jumps = GameView.generateJumps(totalCells: newTotal)
    }
    
    // MARK: - Змеи и лестницы
    static func generateJumps(totalCells: Int) -> [Int: Int] {
        var result: [Int: Int] = [:]
        var usedCells = Set<Int>()
        
        let laddersCount = 3
        let snakesCount = 3
        
        func randomCell(range: ClosedRange<Int>) -> Int {
            var value = Int.random(in: range)
            while usedCells.contains(value) {
                value = Int.random(in: range)
            }
            usedCells.insert(value)
            return value
        }
        
        // Лестницы
        for _ in 0..<laddersCount {
            let start = randomCell(range: 2...(totalCells - 6))
            let end = randomCell(range: (start + 2)...(min(totalCells - 1, start + 8)))
            result[start] = end
        }
        
        // Змеи
        for _ in 0..<snakesCount {
            let start = randomCell(range: 8...(totalCells - 1))
            let end = randomCell(range: 2...(start - 2))
            result[start] = end
        }
        
        return result
    }
    
    // MARK: - Вспомогательные функции
    func calculateColumns(for count: Int) -> [GridItem] {
        if count <= 20 {
            return Array(repeating: GridItem(.flexible()), count: 4)
        } else {
            return Array(repeating: GridItem(.flexible()), count: 5)
        }
    }
    
    func playerColor(_ index: Int) -> Color {
        let colors: [Color] = [.red, .blue, .green, .orange, .purple, .black]
        return colors[index % colors.count]
    }
    
    func borderColor(for cell: Int) -> Color {
        guard let target = jumps[cell] else { return .clear }
        return target > cell ? .green : .red
    }
    
    func jumpDelta(for cell: Int) -> Int? {
        guard let target = jumps[cell] else { return nil }
        return target - cell
    }
    
    func diceEmoji(for value: Int) -> String {
        let faces = ["⚀", "⚁", "⚂", "⚃", "⚄", "⚅"]
        let index = max(1, min(6, value)) - 1
        return faces[index]
    }
    
    func playerCircleText(_ playerIndex: Int) -> Text {
        Text("●").foregroundColor(playerColor(playerIndex))
    }
    
    @ViewBuilder
    func winnerOverlay(player: Int) -> some View {
        VStack(spacing: 16) {
            Text(NSLocalizedString("winner_title", comment: ""))
                .font(.title)
                .bold()

            HStack(spacing: 8) {
                Text(NSLocalizedString("winner_message_prefix", comment: ""))
                Image(systemName: "circle.fill")
                    .foregroundColor(playerColor(player))
                    .font(.system(size: 24))
                Text(NSLocalizedString("winner_message_suffix", comment: ""))
            }
            .font(.title2)

            Button(action: {
                resetGame()
                showWinnerOverlay = false
            }) {
                Text(NSLocalizedString("new_game_button_title", comment: ""))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
        }
        .padding(32)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(radius: 10)
    }

    
}

