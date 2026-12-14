import AVFoundation
import MoxieCore
import PencilKit
import SwiftUI

struct StudyScreen: View {
    let learning: Learning

    @State private var question: Question?
    @State private var recognitionError: String?
    @State private var showsNotWritten = false
    @State private var mistakes = 0
    @State private var pendingJudgment: Task<Void, Never>?
    @State private var recognizer: InkRecognizer?
    @State private var canvas = PKCanvasView()
    @State private var synthesizer = AVSpeechSynthesizer()
    @State private var saveError: String?
    @State private var showsGoalAchieved = false
    @State private var practice: [Word]?
    @State private var history: [PastAnswer] = []
    /// 見返している過去のカード。nil なら今の問題を解いている。
    @State private var reviewIndex: Int?
    @State private var drawingInProgress = PKDrawing()
    @State private var slidesBackward = false
    @Environment(\.dismiss) private var dismiss

    init(learning: Learning) {
        self.learning = learning
        _question = State(
            initialValue: learning.progress.nextWord(on: .today, in: learning.deck, after: nil).map { Question(word: $0) }
        )
    }

    var body: some View {
        let progress = learning.progress
        VStack(spacing: 0) {
            HStack(spacing: 20) {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color.ink)
                        .frame(width: 44, height: 44)
                        .background(.white, in: Circle())
                }
                .accessibilityLabel("ホームへ戻る")
                DailyProgressBar(
                    daily: progress.dailyProgress(on: .today),
                    pending: question.map { isFinished($0.step) ? 1 : 0 } ?? 0
                )
                StreakChip(days: progress.streak(asOf: .today))
            }
            .padding(.horizontal, 28)
            .frame(height: 64)

            if let reviewIndex {
                let past = history[reviewIndex]
                cardZone(
                    id: past.id, word: past.word, step: .finished(past.quality),
                    isNew: false, daysUntilNextReview: past.daysUntilNextReview
                )
                HStack(spacing: 20) {
                    reviewButtons(reviewIndex).frame(width: 176)
                    pad(.finished(past.quality))
                }
                .padding([.horizontal, .bottom], 28)
            } else if let question {
                cardZone(
                    id: question.id, word: question.word, step: question.step,
                    isNew: progress.isNew(question.word.id), daysUntilNextReview: daysUntilNextReview(question)
                )
                // 書き取りパッドとボタンは、問題や段階が変わっても同じ場所に留める。
                // ボタンは左。右手でペンを持ったまま、左手で押せるようにする。
                HStack(spacing: 20) {
                    buttons(question.step).frame(width: 176)
                    pad(question.step)
                }
                .padding([.horizontal, .bottom], 28)
            } else {
                Text("今日出題できる単語はもうありません")
                    .font(.rounded(24))
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color.ground.ignoresSafeArea())
        .overlay {
            if let practice {
                PracticeScreen(learning: learning, words: practice) {
                    withAnimation {
                        self.practice = nil
                        showsGoalAchieved = true
                    }
                }
                .transition(.opacity)
            } else if showsGoalAchieved {
                GoalAchievedView(
                    daily: progress.dailyProgress(on: .today),
                    streak: progress.streak(asOf: .today),
                    answersToRescueYesterday: progress.answersToRescueYesterday(on: .today),
                    finish: { dismiss() },
                    keepGoing: { withAnimation { showsGoalAchieved = false } }
                )
                .transition(.opacity)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .task { recognizer = await InkRecognizer.ready() }
        .onDisappear(perform: recordIfFinished)
        .alert(
            "記録を保存できませんでした",
            isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } }),
            actions: {},
            message: { Text(saveError ?? "") }
        )
    }

    private func cardZone(id: UUID, word: Word, step: QuizStep, isNew: Bool, daysUntilNextReview: Int?) -> some View {
        let back: (() -> Void)? = canGoBack ? { goBack() } : nil
        let forward: (() -> Void)? = reviewIndex == nil ? nil : { goForward() }
        return ZStack {
            HStack {
                peek(systemImage: "chevron.left", label: "前のカードを見る", action: back)
                    .offset(x: -24)
                Spacer()
                peek(systemImage: "chevron.right", label: "次のカードへ進む", action: forward)
                    .offset(x: 24)
            }
            QuestionCard(word: word, step: step, isNew: isNew, daysUntilNextReview: daysUntilNextReview, speak: { speak(word) })
                .frame(maxWidth: 860)
                .frame(height: 236)
                .mistakeShake(trigger: mistakes, in: RoundedRectangle(cornerRadius: 28))
                .padding(.horizontal, 110)
                .id(id)
                // .move は自分の幅ぶんしか動かず、画面の端にカードが残ったまま消える。
                .transition(.asymmetric(
                    insertion: .offset(x: slidesBackward ? -1300 : 1300),
                    removal: .offset(x: slidesBackward ? 1300 : -1300)
                ))
        }
        .frame(height: 290)
    }

    /// 画面の端からのぞく隣のカード。移れる先があるときだけ押せる。
    private func peek(systemImage: String, label: String, action: (() -> Void)?) -> some View {
        Button(action: action ?? {}) {
            RoundedRectangle(cornerRadius: 28)
                .fill(.white.opacity(action == nil ? 0.55 : 0.95))
                .frame(width: 96, height: 204)
                .overlay {
                    if action != nil {
                        Image(systemName: systemImage).font(.system(size: 22, weight: .heavy)).foregroundStyle(Color.ink)
                    }
                }
        }
        .buttonStyle(.plain)
        .disabled(action == nil)
        .accessibilityLabel(label)
    }

    private var canGoBack: Bool {
        !history.isEmpty && reviewIndex != 0
    }

    private func goBack() {
        pendingJudgment?.cancel()
        synthesizer.stopSpeaking(at: .immediate)
        if reviewIndex == nil { drawingInProgress = canvas.drawing }
        show((reviewIndex ?? history.count) - 1, backward: true)
    }

    private func goForward() {
        guard let reviewIndex else { return }
        synthesizer.stopSpeaking(at: .immediate)
        show(reviewIndex + 1 < history.count ? reviewIndex + 1 : nil, backward: false)
    }

    private func show(_ index: Int?, backward: Bool) {
        slidesBackward = backward
        canvas.drawing = index.map { history[$0].drawing } ?? drawingInProgress
        withAnimation(.snappy(duration: 0.35)) { reviewIndex = index }
    }

    private func reviewButtons(_ index: Int) -> some View {
        VStack(spacing: 12) {
            Text("見返し中\n記録は変わりません")
                .font(.rounded(14))
                .foregroundStyle(Color.mutedInk)
                .multilineTextAlignment(.center)
                .frame(minHeight: 60)
            Button(action: goForward) {
                VStack(spacing: 10) {
                    Image(systemName: "arrow.right").font(.system(size: 36, weight: .heavy))
                    Text(index + 1 < history.count ? "次へ" : "問題に戻る")
                }
            }
            .buttonStyle(PrimaryPadButtonStyle())
        }
    }

    private func daysUntilNextReview(_ question: Question) -> Int? {
        guard case .finished(let quality) = question.step else { return nil }
        return learning.progress.daysUntilNextReview(afterAnswering: quality, for: question.word.id, on: .today)
    }

    private func pad(_ step: QuizStep) -> some View {
        let shape = RoundedRectangle(cornerRadius: 28)
        return ZStack(alignment: .topLeading) {
            PadGrid()
            CanvasView(canvas: canvas, isEditable: reviewIndex == nil)
            status(step)
                .padding(.leading, 22)
                .padding(.top, 16)
                .allowsHitTesting(false)
        }
        .background(.white)
        .clipShape(shape)
        .overlay { shape.strokeBorder(Color.hairline, lineWidth: 2) }
    }

    @ViewBuilder
    private func status(_ step: QuizStep) -> some View {
        if recognizer == nil {
            HStack(spacing: 10) {
                ProgressView()
                Text("認識モデルをダウンロードしています(初回のみ、通信が必要です)")
            }
            .font(.rounded(15))
            .foregroundStyle(Color.mutedInk)
        } else if let recognitionError {
            pill("認識に失敗しました: \(recognitionError)", fill: .ink)
        } else if case .finished(let quality) = step {
            switch quality {
            case .recalled: pill("正解", fill: .vermilion)
            case .recalledWithHint: pill("正解(ヒントあり)", fill: .vermilion)
            case .forgot: pill("書けた", fill: .ink)
            }
        } else if showsNotWritten {
            pill(step == .revealed ? "まだ書けていません。上の答えを見ながら書いてください" : "まだ書けていません", fill: .ink)
        } else {
            Text(step == .revealed ? "上の答えを見ながら書いてください" : "簡体字で書いてください")
                .font(.rounded(15))
                .foregroundStyle(Color.mutedInk)
                .frame(height: 34)
        }
    }

    private func pill(_ label: String, fill: Color) -> some View {
        Text(label)
            .font(.rounded(16, .heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(height: 34)
            .background(fill, in: Capsule())
    }

    private func buttons(_ step: QuizStep) -> some View {
        VStack(spacing: 12) {
            switch step {
            case .writing:
                eraseButtons
                Button("ヒント") { apply(.showHint) }.buttonStyle(SecondaryPadButtonStyle(kind: .outlined))
                judgeButton
            case .hinted:
                eraseButtons
                Button("答えを見る") { apply(.reveal) }.buttonStyle(SecondaryPadButtonStyle(kind: .outlined))
                judgeButton
            case .revealed:
                eraseButtons
                Button("書けたことに\nして次へ") {
                    apply(.written)
                    next()
                }
                .buttonStyle(SecondaryPadButtonStyle(kind: .ghost))
                judgeButton
            case .finished:
                Button("書けていなかった") { apply(.dispute) }.buttonStyle(SecondaryPadButtonStyle(kind: .ghost))
                Button(action: next) {
                    VStack(spacing: 10) {
                        Image(systemName: "arrow.right").font(.system(size: 36, weight: .heavy))
                        Text("次へ")
                    }
                }
                .buttonStyle(PrimaryPadButtonStyle())
            }
        }
    }

    private var eraseButtons: some View {
        HStack(spacing: 10) {
            Button("1画戻す", action: undoStroke)
            Button("消す", action: clear)
        }
        .buttonStyle(SecondaryPadButtonStyle(kind: .plain))
    }

    private func undoStroke() {
        var drawing = canvas.drawing
        guard !drawing.strokes.isEmpty else { return }
        drawing.strokes.removeLast()
        pendingJudgment?.cancel()
        canvas.drawing = drawing
        showsNotWritten = false
    }

    private var judgeButton: some View {
        Button("判定") {
            pendingJudgment?.cancel()
            pendingJudgment = Task { await judge() }
        }
        .buttonStyle(PrimaryPadButtonStyle())
        .disabled(recognizer == nil)
    }

    private func judge() async {
        guard let recognizer, let question, !isFinished(question.step), reviewIndex == nil else { return }
        let strokes = canvas.drawing.inkStrokes
        guard !strokes.isEmpty else {
            notWritten()
            return
        }
        do {
            let candidates = try await recognizer.candidates(for: strokes, writingAreaSize: canvas.bounds.size)
            // 認識している間に消されたり別のカードへ移られたりしていたら、この結果は古い。
            guard !Task.isCancelled else { return }
            recognitionError = nil
            if WritingJudgment.isWritten(question.word.hanzi, candidates: candidates) {
                apply(.written)
            } else {
                self.question?.failedJudgments += 1
                notWritten()
            }
        } catch {
            guard !Task.isCancelled else { return }
            recognitionError = error.localizedDescription
        }
    }

    private func notWritten() {
        showsNotWritten = true
        mistakes += 1
    }

    private func apply(_ event: QuizStep.Event) {
        guard var question else { return }
        let wasAnswerVisible = question.step.isAnswerVisible
        question.step = question.step.applying(event)
        withAnimation(.spring(duration: 0.35, bounce: 0.45)) { self.question = question }
        showsNotWritten = false
        if isFinished(question.step) { pendingJudgment?.cancel() }
        if question.step.isAnswerVisible, !wasAnswerVisible { speak(question.word) }
    }

    private func isFinished(_ step: QuizStep) -> Bool {
        if case .finished = step { true } else { false }
    }

    private func clear() {
        pendingJudgment?.cancel()
        canvas.drawing = PKDrawing()
        recognitionError = nil
        showsNotWritten = false
    }

    /// 記録は次の問題へ進むときに付ける。正解の直後に付けると、「書けていなかった」の申告で覆せない。
    private func recordIfFinished() {
        guard let question, case .finished(let quality) = question.step else { return }
        do {
            try learning.record(quality, failedJudgments: question.failedJudgments, for: question.word)
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func next() {
        guard let question else { return }
        if case .finished(let quality) = question.step {
            // 次の復習までの日数は記録の前にしか求められない。記録後に求めると、もう一度答えた場合の日数になる。
            history.append(PastAnswer(
                word: question.word, quality: quality,
                daysUntilNextReview: daysUntilNextReview(question) ?? 0, drawing: canvas.drawing
            ))
        }
        slidesBackward = false
        let wasAchieved = learning.progress.dailyProgress(on: .today).isAchieved
        recordIfFinished()
        if !wasAchieved, learning.progress.dailyProgress(on: .today).isAchieved {
            // まちがえた語の書き取りを、達成の画面より先に済ませる。
            let missed = learning.wordsToPractice(on: .today)
            withAnimation {
                if missed.isEmpty { showsGoalAchieved = true } else { practice = missed }
            }
        }
        synthesizer.stopSpeaking(at: .immediate)
        clear()
        let nextQuestion = learning.progress
            .nextWord(on: .today, in: learning.deck, after: question.word.id)
            .map { Question(word: $0) }
        withAnimation(.snappy(duration: 0.35)) { self.question = nextQuestion }
    }

    private func speak(_ word: Word) {
        // 語だけを先に読む。例文の中では前後の音とつながり、語の発音を聞き取りにくい。
        let sentence = word.example.map { $0.before + word.hanzi + $0.after }
        for text in [word.hanzi, sentence].compactMap({ $0 }) {
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
            synthesizer.speak(utterance)
        }
    }
}

/// 答え終えて記録した問題。前のカードとして見返すために、書いた字ごと残す。
private struct PastAnswer {
    let id = UUID()
    let word: Word
    let quality: AnswerQuality
    let daysUntilNextReview: Int
    let drawing: PKDrawing
}

private struct Question: Equatable {
    // 残りが1語だと同じ語が続けて出る。語の ID ではカードが入れ替わったと分からず、流れる動きが出ない。
    let id = UUID()
    let word: Word
    var step = QuizStep.writing
    var failedJudgments = 0
}

extension PKDrawing {
    var inkStrokes: [[InkPoint]] {
        guard let start = strokes.map(\.path.creationDate).min() else { return [] }
        return strokes.map { stroke in
            let strokeStart = stroke.path.creationDate.timeIntervalSince(start)
            return stroke.path.interpolatedPoints(by: .distance(2)).map { point in
                let location = point.location.applying(stroke.transform)
                return InkPoint(
                    x: location.x, y: location.y,
                    milliseconds: Int((strokeStart + point.timeOffset) * 1000)
                )
            }
        }
    }
}

/// 字の大きさの目安になる薄いマス目。等間隔に並べるだけで、文字数は示さない。
private struct PadGrid: View {
    var body: some View {
        Canvas { context, size in
            let cell: CGFloat = 176
            var lines = Path()
            for x in stride(from: CGFloat(14), through: size.width, by: cell) {
                lines.move(to: CGPoint(x: x, y: 0))
                lines.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: cell, through: size.height, by: cell) {
                lines.move(to: CGPoint(x: 0, y: y))
                lines.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(lines, with: .color(.hairline.opacity(0.6)), lineWidth: 1.5)
        }
    }
}

struct CanvasView: UIViewRepresentable {
    let canvas: PKCanvasView
    let isEditable: Bool

    func makeUIView(context: Context) -> PKCanvasView {
        canvas.drawingPolicy = .anyInput
        canvas.tool = PKInkingTool(.pen, color: UIColor(Color.ink), width: 8)
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        // ダークモードでは PencilKit がインクの色を反転させ、白いパッドの上で字が見えなくなる。
        canvas.overrideUserInterfaceStyle = .light
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        canvas.isUserInteractionEnabled = isEditable
    }
}
