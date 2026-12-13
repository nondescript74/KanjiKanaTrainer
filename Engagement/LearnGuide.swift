//
//  LearnGuide.swift
//  KanjiKanaTrainer
//
//  Watch and draw on one canvas (Lane 54, 2026-12-10). The Learn screen plays a character's
//  strokes underneath the drawing canvas, then the learner draws on the same square, with an
//  optional faint outline to trace.
//

import SwiftUI
import Combine

/// Plays a glyph's strokes one point at a time, at the same pace as the old demo screen
/// (15 ms per point, 300 ms between strokes), then says the character.
@MainActor
final class StrokeAnimator: ObservableObject {
    @Published private(set) var drawnStrokes: [[CGPoint]] = []
    @Published private(set) var currentStroke: [CGPoint] = []
    @Published private(set) var isPlaying = false
    /// True once the demo has finished (or the learner started drawing over it): the cue for
    /// "Your turn" and the glowing start dot. False while a new character's demo is pending.
    @Published private(set) var demoDone = false

    private var task: Task<Void, Never>?

    /// Starts (or restarts) the animation for `glyph`. A glyph with no stroke data is only spoken.
    func play(_ glyph: CharacterGlyph, speakWhenDone: Bool = true) {
        stop()
        demoDone = false
        guard !glyph.strokes.isEmpty else {
            demoDone = true
            if speakWhenDone { glyph.playPronunciation() }
            return
        }
        isPlaying = true
        task = Task { [weak self] in
            for stroke in glyph.strokes {
                let points = stroke.points.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) }
                guard !points.isEmpty else { continue }
                for point in points {
                    if Task.isCancelled { return }
                    self?.currentStroke.append(point)
                    try? await Task.sleep(nanoseconds: 15_000_000)
                }
                if Task.isCancelled { return }
                if let self {
                    self.drawnStrokes.append(self.currentStroke)
                    self.currentStroke = []
                }
                try? await Task.sleep(nanoseconds: 300_000_000)
            }
            if Task.isCancelled { return }
            self?.isPlaying = false
            self?.demoDone = true
            if speakWhenDone { glyph.playPronunciation() }
        }
    }

    /// Stops the animation and clears what it drew. Counts as the demo being over, so the
    /// learner who starts drawing early still gets the start dots.
    func stop() {
        task?.cancel()
        task = nil
        isPlaying = false
        drawnStrokes = []
        currentStroke = []
        demoDone = true
    }

    /// Clears everything before moving to another character, so no start dot shows for the new
    /// character until its demo has played.
    func reset() {
        stop()
        demoDone = false
    }
}

/// Draws strokes fitted into a square, using the glyph's own bounding box (as the demo screen did).
/// Used under the drawing canvas for the animation and for the faint tracing outline.
struct GlyphStrokeCanvas: View {
    let glyph: CharacterGlyph
    let strokes: [[CGPoint]]
    var color: Color = .blue
    var lineWidth: CGFloat = 6

    var body: some View {
        Canvas { context, size in
            guard let fit = GlyphFit(glyph: glyph, size: size) else { return }
            for stroke in strokes where stroke.count > 1 {
                var path = Path()
                path.move(to: fit.map(stroke[0]))
                for point in stroke.dropFirst() {
                    path.addLine(to: fit.map(point))
                }
                context.stroke(path, with: .color(color),
                               style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            }
        }
        .allowsHitTesting(false)
    }

    /// Every stroke of the glyph, for the tracing outline.
    static func allStrokes(of glyph: CharacterGlyph) -> [[CGPoint]] {
        glyph.strokes.map { $0.points.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) } }
    }
}
