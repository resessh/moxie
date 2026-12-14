import MoxieCore
import PencilKit
import SwiftUI

/// 今日まちがえた語を、練習帳のように 5 回ずつ書く。学習の記録には影響しない。
struct PracticeScreen: View {
    let learning: Learning
    let words: [Word]
    let finish: () -> Void

    private static let repetitions = 5

    @State private var wordIndex = 0
    @State private var attempts: [UIImage] = []
    @State private var hidesModel = false
    @State private var canvas = PKCanvasView()
    @State private var recognizer: InkRecognizer?
    @State private var pendingJudgment: Task<Void, Never>?
    @State private var mistakes = 0
    @State private var recognitionError: String?

    private var word: Word { words[wordIndex] }
    private var characters: [Character] { Array(word.hanzi) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 20) {
                Button(action: finish) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color.ink)
                        .frame(width: 44, height: 44)
                        .background(.white, in: Circle())
                }
                .accessibilityLabel("練習を終える")
                Text("書き取り練習")
                    .font(.rounded(15, .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 36)
                    .background(Color.practiceGreen, in: Capsule())
                ProgressView(
                    value: Double(wordIndex * Self.repetitions + attempts.count),
                    total: Double(words.count * Self.repetitions)
                )
                .tint(Color.practiceGreen)
                .scaleEffect(y: 3)
                Text("\(wordIndex + 1)語目 / \(words.count)語")
                    .font(.rounded(18, .heavy))
                    .monospacedDigit()
            }
            .padding(.horizontal, 28)
            .frame(height: 64)

            sheet
                .padding(.horizontal, 28)
                .padding(.top, 4)
                .padding(.bottom, 20)

            HStack(spacing: 20) {
                buttons.frame(width: 176)
                pad
            }
            .padding([.horizontal, .bottom], 28)
        }
        .foregroundStyle(Color.ink)
        .background(Color.ground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task { recognizer = await InkRecognizer.ready() }
    }

    private var sheet: some View {
        VStack(spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 18) {
                Text("生字练习").font(.hanzi(24)).foregroundStyle(Color.practiceGreen)
                Text(word.meaning).font(.rounded(22, .heavy))
                Text(word.pinyin).font(.rounded(20)).foregroundStyle(Color.mutedInk)
                Spacer()
                Text("今日まちがえた語を、\(Self.repetitions)回ずつ書きます")
                    .font(.rounded(14))
                    .foregroundStyle(Color.mutedInk)
            }
            .lineLimit(1)
            .padding(.bottom, 10)
            .overlay(alignment: .bottom) { Color.practiceGreen.frame(height: 2) }

            GeometryReader { geometry in
                let groups = Self.repetitions + 1
                let cell = min(76, (geometry.size.width - CGFloat(groups - 1) * 14) / CGFloat(groups * characters.count))
                HStack(spacing: 0) {
                    model(cell: cell)
                    ForEach(0..<Self.repetitions, id: \.self) { index in
                        Spacer(minLength: 14)
                        attempt(index, cell: cell)
                    }
                }
            }
            .frame(height: 104)
        }
        .padding(.horizontal, 30)
        .padding(.top, 16)
        .padding(.bottom, 22)
        .background(
            RoundedRectangle(cornerRadius: 10).fill(Color.practicePaper).shadow(color: Color.ink.opacity(0.1), radius: 15, y: 10)
        )
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.practiceGreen, lineWidth: 2) }
    }

    private func model(cell: CGFloat) -> some View {
        VStack(spacing: 6) {
            Text("手本").font(.rounded(14)).foregroundStyle(Color.vermilion)
            HStack(spacing: 0) {
                ForEach(Array(characters.enumerated()), id: \.offset) { _, character in
                    GridCell(size: cell, lineWidth: 2)
                        .overlay {
                            if !hidesModel {
                                Text(String(character)).font(.hanzi(cell * 0.72)).foregroundStyle(Color.vermilion)
                            }
                        }
                }
            }
        }
    }

    private func attempt(_ index: Int, cell: CGFloat) -> some View {
        let isCurrent = index == attempts.count
        return VStack(spacing: 6) {
            Text("\(index + 1)回目")
                .font(.rounded(14))
                .foregroundStyle(isCurrent ? Color.indigoAction : Color.mutedInk)
            HStack(spacing: 0) {
                ForEach(characters.indices, id: \.self) { _ in GridCell(size: cell, lineWidth: 2) }
            }
            .overlay {
                if index < attempts.count {
                    Image(uiImage: attempts[index]).resizable().scaledToFit()
                }
            }
            .overlay {
                if isCurrent { Rectangle().strokeBorder(Color.indigoAction, lineWidth: 4).padding(-4) }
            }
            .overlay(alignment: .topTrailing) {
                if index < attempts.count {
                    // 先生が付ける赤丸。書けたことだけを示し、字の良し悪しは評価しない。
                    Circle()
                        .strokeBorder(Color.vermilion, lineWidth: 3)
                        .background(Circle().fill(.white.opacity(0.6)))
                        .frame(width: 30, height: 30)
                        .offset(x: 10, y: -8)
                        .transition(.scale(scale: 2).combined(with: .opacity))
                        .accessibilityLabel("書けた")
                }
            }
        }
    }

    private var buttons: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Button("1画戻す", action: undoStroke)
                Button("消す", action: clear)
            }
            .buttonStyle(SecondaryPadButtonStyle(kind: .plain))
            Button(hidesModel ? "手本を見せる" : "手本を隠す") { hidesModel.toggle() }
                .buttonStyle(SecondaryPadButtonStyle(kind: .outlined))
            Button("判定") {
                pendingJudgment?.cancel()
                pendingJudgment = Task { await judge() }
            }
            .buttonStyle(PrimaryPadButtonStyle())
            .disabled(recognizer == nil || attempts.count == Self.repetitions)
        }
    }

    private var pad: some View {
        let shape = RoundedRectangle(cornerRadius: 10)
        return GeometryReader { geometry in
            let boxes = Self.boxes(in: geometry.size, count: characters.count)
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    ForEach(characters.indices, id: \.self) { _ in GridCell(size: boxes.height, lineWidth: 3) }
                }
                .position(x: boxes.midX, y: boxes.midY)
                CanvasView(canvas: canvas, isEditable: true)
                Text(status)
                    .font(.rounded(15, .heavy))
                    .foregroundStyle(Color.indigoAction)
                    .padding(.leading, 20)
                    .padding(.top, 14)
                    .allowsHitTesting(false)
            }
        }
        .background(Color.practicePaper)
        .clipShape(shape)
        .overlay { shape.strokeBorder(Color.practiceGreen, lineWidth: 2) }
        .mistakeShake(trigger: mistakes, in: shape)
    }

    private var status: String {
        if recognizer == nil { return "認識モデルを準備しています" }
        if let recognitionError { return "認識に失敗しました: \(recognitionError)" }
        return "\(min(attempts.count + 1, Self.repetitions))回目 / \(Self.repetitions)回"
    }

    /// 書く枠。パッドの中央に、字の数だけ正方形を並べる。
    private static func boxes(in size: CGSize, count: Int) -> CGRect {
        let side = min(290, size.height - 80, (size.width - 40) / CGFloat(count))
        let width = side * CGFloat(count)
        return CGRect(x: (size.width - width) / 2, y: (size.height - side) / 2, width: width, height: side)
    }

    private func undoStroke() {
        var drawing = canvas.drawing
        guard !drawing.strokes.isEmpty else { return }
        drawing.strokes.removeLast()
        pendingJudgment?.cancel()
        canvas.drawing = drawing
    }

    private func clear() {
        pendingJudgment?.cancel()
        canvas.drawing = PKDrawing()
    }

    private func judge() async {
        guard let recognizer, attempts.count < Self.repetitions else { return }
        let drawing = canvas.drawing
        let strokes = drawing.inkStrokes
        guard !strokes.isEmpty else {
            mistakes += 1
            return
        }
        do {
            let candidates = try await recognizer.candidates(for: strokes, writingAreaSize: canvas.bounds.size)
            guard !Task.isCancelled else { return }
            recognitionError = nil
            guard WritingJudgment.isWritten(word.hanzi, candidates: candidates) else {
                mistakes += 1
                return
            }
            let boxes = Self.boxes(in: canvas.bounds.size, count: characters.count)
            var image = UIImage()
            // 既定の外観のまま画像にすると、ダークモードの端末ではインクが白く反転する。
            UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
                image = drawing.image(from: boxes, scale: 2)
            }
            withAnimation(.spring(duration: 0.35, bounce: 0.45)) { attempts.append(image) }
            canvas.drawing = PKDrawing()
            if attempts.count == Self.repetitions { await advance() }
        } catch {
            guard !Task.isCancelled else { return }
            recognitionError = error.localizedDescription
        }
    }

    private func advance() async {
        learning.markPracticed(word)
        // 5 つ目の赤丸を見せてから次の語へ移る。
        try? await Task.sleep(for: .seconds(0.8))
        if wordIndex + 1 < words.count {
            withAnimation {
                attempts = []
                wordIndex += 1
            }
        } else {
            finish()
        }
    }
}

/// 練習帳の田字格。1 字ぶんの枠と、中心を示す破線の十字。
private struct GridCell: View {
    let size: CGFloat
    let lineWidth: CGFloat

    var body: some View {
        Canvas { context, size in
            var cross = Path()
            cross.move(to: CGPoint(x: 0, y: size.height / 2))
            cross.addLine(to: CGPoint(x: size.width, y: size.height / 2))
            cross.move(to: CGPoint(x: size.width / 2, y: 0))
            cross.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            context.stroke(cross, with: .color(.practiceGuide), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
        }
        .frame(width: size, height: size)
        .background(.white)
        .border(Color.practiceGreen, width: lineWidth)
    }
}
