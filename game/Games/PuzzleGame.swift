import SwiftUI

/// 3x3 kaydırmalı sayı bulmacası. Karıştırma çözülmüş hâlden geçerli
/// hamlelerle yapıldığı için her bulmaca çözülebilir.
struct PuzzleGame: View {
    let level: Int
    @Binding var stars: Int
    var onAnswer: (Bool) -> Void = { _ in }

    private static let solved = [1, 2, 3, 4, 5, 6, 7, 8, 0]
    private static let tileSize: CGFloat = 96

    @State private var tiles = PuzzleGame.solved
    @State private var moves = 0
    @State private var praise: String?

    private var isSolved: Bool { tiles == Self.solved && moves > 0 }

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                InfoPill(symbol: "hand.tap.fill", text: "\(moves) hamle")
                Spacer()
                Button(action: shuffle) {
                    Label("Karıştır", systemImage: "shuffle")
                        .font(.kid(16, .heavy))
                        .padding(.horizontal, 16)
                        .frame(height: 44)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.ink, cornerRadius: 22, depth: 4))
            }

            Text("Sayıları 1'den 8'e sırala!")
                .font(.kid(20, .heavy))
                .foregroundStyle(Theme.ink)

            LazyVGrid(columns: Array(repeating: GridItem(.fixed(Self.tileSize), spacing: 12), count: 3), spacing: 12) {
                ForEach(tiles, id: \.self) { n in
                    if n == 0 {
                        Color.clear
                            .frame(width: Self.tileSize, height: Self.tileSize)
                            .padding(.bottom, 6)
                    } else {
                        let inPlace = tiles.firstIndex(of: n) == n - 1
                        Button { move(n) } label: {
                            Text("\(n)")
                                .font(.kid(40, .heavy))
                                .frame(width: Self.tileSize, height: Self.tileSize)
                        }
                        .buttonStyle(ChunkyButtonStyle(tint: inPlace ? .grass : .sky, cornerRadius: 22))
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Theme.track))

            if isSolved {
                Button(action: shuffle) {
                    Label("Yeni bulmaca", systemImage: "arrow.clockwise")
                        .font(.kid(22, .heavy))
                        .padding(.horizontal, 28)
                        .frame(height: 62)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .grass))
                .transition(.scale.combined(with: .opacity))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .animation(.spring, value: isSolved)
        .overlay { CelebrationOverlay(text: praise) }
        .sensoryFeedback(.success, trigger: stars)
        .onAppear { if moves == 0 && tiles == Self.solved { shuffle() } }
    }

    private func neighbors(of index: Int) -> [Int] {
        let row = index / 3, col = index % 3
        var result: [Int] = []
        if row > 0 { result.append(index - 3) }
        if row < 2 { result.append(index + 3) }
        if col > 0 { result.append(index - 1) }
        if col < 2 { result.append(index + 1) }
        return result
    }

    private func move(_ n: Int) {
        guard n != 0, !isSolved,
              let index = tiles.firstIndex(of: n),
              let blank = tiles.firstIndex(of: 0),
              neighbors(of: index).contains(blank) else { return }
        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
            tiles.swapAt(index, blank)
        }
        moves += 1
        if tiles == Self.solved {
            onAnswer(true)
            stars += 1
            praise = "Çözdün!"
            Speaker.shared.say("Bulmacayı çözdün! \(Speaker.praises.randomElement() ?? "")")
            Task {
                try? await Task.sleep(for: .seconds(1.8))
                praise = nil
            }
        }
    }

    private func shuffle() {
        var board = Self.solved
        let steps = [8, 16, 30, 60][min(max(level, 1), 4) - 1]
        repeat {
            var previous = -1
            for _ in 0..<steps {
                let blank = board.firstIndex(of: 0) ?? 8
                let options = neighbors(of: blank).filter { $0 != previous }
                guard let next = options.randomElement() else { continue }
                board.swapAt(blank, next)
                previous = blank
            }
        } while board == Self.solved
        withAnimation { tiles = board }
        moves = 0
    }
}
