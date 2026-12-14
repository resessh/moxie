import Foundation
import MLKitCommon
import MLKitDigitalInkRecognition

struct InkPoint: Sendable {
    let x: Double
    let y: Double
    let milliseconds: Int
}

/// 簡体字の手書き認識。モデルは初回に通信で取得する。
actor InkRecognizer {
    private static var model: DigitalInkRecognitionModel {
        DigitalInkRecognitionModel(
            modelIdentifier: DigitalInkRecognitionModelIdentifier(forLanguageTag: "zh-Hani-CN")!
        )
    }

    static var isModelDownloaded: Bool {
        ModelManager.modelManager().isModelDownloaded(model)
    }

    static func startModelDownload() {
        ModelManager.modelManager().download(
            model,
            conditions: ModelDownloadConditions(allowsCellularAccess: true, allowsBackgroundDownloading: true)
        )
    }

    /// モデルが揃う前に作った認識器が使える保証はないので、取得を待ってから作る。待つ間に画面が閉じられたら nil。
    static func ready() async -> InkRecognizer? {
        if !isModelDownloaded {
            startModelDownload()
            while !isModelDownloaded {
                do {
                    try await Task.sleep(for: .seconds(1))
                } catch {
                    return nil
                }
            }
        }
        return InkRecognizer()
    }

    private let recognizer = DigitalInkRecognizer.digitalInkRecognizer(
        options: DigitalInkRecognizerOptions(model: InkRecognizer.model)
    )

    /// 書かれた内容の候補を、確からしい順に返す。
    func candidates(for strokes: [[InkPoint]], writingAreaSize: CGSize) async throws -> [String] {
        let ink = Ink(strokes: strokes.map { points in
            Stroke(points: points.map { StrokePoint(x: Float($0.x), y: Float($0.y), t: $0.milliseconds) })
        })
        let context = DigitalInkRecognitionContext(
            preContext: "",
            writingArea: WritingArea(width: Float(writingAreaSize.width), height: Float(writingAreaSize.height))
        )
        return try await withCheckedThrowingContinuation { continuation in
            // @Sendable を外すと、このクロージャは actor に隔離されたものと推論され、
            // ML Kit が別スレッドから呼んだ時点で実行時チェックに掛かって落ちる。
            recognizer.recognize(ink: ink, context: context) { @Sendable result, error in
                if let result {
                    continuation.resume(returning: result.candidates.map(\.text))
                } else {
                    continuation.resume(throwing: error ?? CocoaError(.featureUnsupported))
                }
            }
        }
    }
}
