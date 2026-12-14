import CoreText
import SwiftUI

@main
struct MoxieApp: App {
    @State private var learning = Result { try Learning.load() }

    init() {
        let font = Bundle.main.url(forResource: "LXGWWenKaiGB-Regular", withExtension: "ttf")!
        let registered = CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
        assert(registered)
    }

    var body: some Scene {
        WindowGroup {
            switch learning {
            case .success(let learning):
                NavigationStack {
                    HomeScreen(learning: learning)
                }
                // 配色を明るい地で決めてあり、ダークモード用の色はまだない。
                .preferredColorScheme(.light)
            case .failure(let error):
                ContentUnavailableView(
                    "学習記録を読み込めませんでした",
                    systemImage: "exclamationmark.triangle",
                    description: Text(error.localizedDescription)
                )
            }
        }
    }
}
