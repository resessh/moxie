import SwiftUI

extension View {
    /// 不正解の合図。`trigger` が変わるたびに、一瞬色を重ねて左右に震える。
    func mistakeShake(trigger: Int, in shape: some Shape) -> some View {
        keyframeAnimator(initialValue: MistakeShake(), trigger: trigger) { content, shake in
            content
                .overlay { shape.fill(Color.mistake.opacity(shake.tint)).allowsHitTesting(false) }
                .offset(x: shake.offset)
        } keyframes: { _ in
            KeyframeTrack(\.offset) {
                for x in [-16.0, 16, -12, 12, -6, 0] {
                    CubicKeyframe(x, duration: 0.07)
                }
            }
            KeyframeTrack(\.tint) {
                LinearKeyframe(0.6, duration: 0.07)
                LinearKeyframe(0.6, duration: 0.2)
                LinearKeyframe(0, duration: 0.3)
            }
        }
    }
}

private struct MistakeShake {
    var offset = 0.0
    var tint = 0.0
}
