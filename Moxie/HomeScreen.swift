import MoxieCore
import SwiftUI

struct HomeScreen: View {
    let learning: Learning

    @Environment(\.scenePhase) private var scenePhase
    @State private var today = Day.today
    @State private var practice: [Word]?

    var body: some View {
        let progress = learning.progress
        let daily = progress.dailyProgress(on: today)
        VStack(spacing: 48) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("Moxie").font(.rounded(40, .heavy))
                Text("默写").font(.hanzi(26)).foregroundStyle(Color.vermilion)
            }

            VStack(spacing: 4) {
                Text("\(progress.streak(asOf: today))")
                    .font(.rounded(96, .heavy))
                    .monospacedDigit()
                Text("日連続").font(.rounded(22))
            }

            VStack(spacing: 8) {
                Text("今日の回答").font(.rounded(18)).foregroundStyle(Color.mutedInk)
                DailyProgressBar(daily: daily)
                    .frame(maxWidth: 420)
                if daily.isAchieved {
                    Text("今日の目標を達成しました").font(.rounded(18)).foregroundStyle(Color.vermilion)
                }
            }

            if let remaining = progress.answersToRescueYesterday(on: today) {
                Text("あと \(remaining) 問答えると、昨日の休みを取り戻せます")
                    .font(.rounded(18))
                    .foregroundStyle(Color.indigoAction)
            }

            NavigationLink {
                StudyScreen(learning: learning)
            } label: {
                Text("学習を始める")
            }
            .buttonStyle(PrimaryPadButtonStyle())
            .frame(width: 320, height: 84)

            let missed = learning.wordsToPractice(on: today)
            if !missed.isEmpty {
                Button("今日まちがえた \(missed.count) 語を書き取り練習") { practice = missed }
                    .font(.rounded(18))
                    .foregroundStyle(Color.practiceGreen)
            }
        }
        .navigationDestination(isPresented: Binding(get: { practice != nil }, set: { if !$0 { practice = nil } })) {
            if let practice {
                PracticeScreen(learning: learning, words: practice) { self.practice = nil }
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(Color.ink)
        .background(Color.ground.ignoresSafeArea())
        .onAppear { today = .today }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { today = .today }
        }
    }
}
