import SwiftUI

extension Color {
    static let ground = Color(red: 0xE9 / 255, green: 0xEE / 255, blue: 0xF5 / 255)
    static let ink = Color(red: 0x1B / 255, green: 0x23 / 255, blue: 0x30 / 255)
    static let mutedInk = Color(red: 0x56 / 255, green: 0x60 / 255, blue: 0x7A / 255)
    static let hairline = Color(red: 0xD2 / 255, green: 0xDA / 255, blue: 0xE7 / 255)
    static let indigoAction = Color(red: 0x38 / 255, green: 0x47 / 255, blue: 0xC8 / 255)
    static let indigoShade = Color(red: 0x26 / 255, green: 0x31 / 255, blue: 0x8F / 255)
    /// ごほうび(正解の朱印、進んだ1問)専用。誤りの表示には使わない。
    static let vermilion = Color(red: 0xC9 / 255, green: 0x2A / 255, blue: 0x1E / 255)
    static let rewardTint = Color(red: 0xFF / 255, green: 0xF4 / 255, blue: 0xE8 / 255)
    static let gold = Color(red: 0xE8 / 255, green: 0xA3 / 255, blue: 0x17 / 255)
    static let practiceGreen = Color(red: 0x2F / 255, green: 0x8F / 255, blue: 0x63 / 255)
    static let practiceGuide = Color(red: 0x9C / 255, green: 0xCB / 255, blue: 0xB3 / 255)
    static let practicePaper = Color(red: 0xFF / 255, green: 0xFD / 255, blue: 0xF4 / 255)
    /// 不正解の合図。赤系は朱(ごほうび)と紛れるので使わない。
    static let mistake = Color(red: 0xF5 / 255, green: 0xC5 / 255, blue: 0x18 / 255)
}

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    // ゴシック体(PingFang)は「辶」などを図案化していて、手で書く形が読み取れない。
    // 中国の教科書と同じ楷書体で、大陸の標準字形に合わせたフォントを同梱して使う。
    static func hanzi(_ size: CGFloat) -> Font {
        .custom("LXGWWenKaiGB-Regular", size: size)
    }
}

/// 主操作(判定・次へ)。押し込める厚みを持たせ、常に同じ場所にある一番大きなボタンにする。
struct PrimaryPadButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let depth: CGFloat = 6
        configuration.label
            .font(.rounded(26, .heavy))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.indigoAction, in: RoundedRectangle(cornerRadius: 28))
            .offset(y: configuration.isPressed ? depth : 0)
            .background(Color.indigoShade, in: RoundedRectangle(cornerRadius: 28).offset(y: depth))
            .padding(.bottom, depth)
            .opacity(isEnabled ? 1 : 0.4)
    }
}

struct SecondaryPadButtonStyle: ButtonStyle {
    enum Kind { case plain, outlined, ghost }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 20)
        configuration.label
            .font(.rounded(kind == .ghost ? 15 : 18))
            .multilineTextAlignment(.center)
            .foregroundStyle(kind == .outlined ? Color.indigoAction : kind == .ghost ? Color.mutedInk : Color.ink)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(kind == .ghost ? Color.clear : Color.white, in: shape)
            .overlay {
                switch kind {
                case .plain: EmptyView()
                case .outlined: shape.strokeBorder(Color.indigoAction, lineWidth: 2)
                case .ghost: shape.strokeBorder(Color.mutedInk.opacity(0.45), lineWidth: 2)
                }
            }
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}
