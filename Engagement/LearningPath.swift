//
//  LearningPath.swift
//  KanjiKanaTrainer
//
//  The simple home screen (2026-12-13): one big Start card and four small topic cards.
//  Every topic is a sequence of sets in a fixed order; a tap opens the first set in that
//  sequence without a star yet. Every character offered here has stroke data, so the demo
//  always draws and practice can always be scored (the First 100 sets with missing stroke
//  data are left off the home screen).
//
//  Also here: the watch-then-draw phases of the Learn screen, and where to put the glowing
//  start dot on the drawing square.
//

import SwiftUI

/// One set in a topic: the characters practised in one sitting.
struct LearningStep: Identifiable, Hashable {
    /// Stable key, e.g. "chinese.numbers1to10".
    let id: String
    /// Short title for the Start card, e.g. "Numbers 1-10".
    let title: String
    let glyphIDs: [CharacterID]
}

/// One small card on the home screen: a topic whose sets are done in order.
struct LearningTrack: Identifiable {
    let id: String
    /// One or two words a child can read, e.g. "Numbers".
    let title: String
    /// The character shown big on the card, e.g. "一".
    let symbol: String
    let accent: Color
    let steps: [LearningStep]
}

@MainActor
enum LearningPath {

    /// The four topics for a script, in home-screen order.
    static func tracks(for script: RootView.KanaScript, env: AppEnvironment) -> [LearningTrack] {
        switch script {
        case .chineseNumbers: return chineseTracks(env: env)
        case .hiragana: return kanaTracks(hiragana: true, env: env)
        case .katakana: return kanaTracks(hiragana: false, env: env)
        }
    }

    /// The first set in the topic that isn't done; when all are done, the first set again.
    static func nextStep(in track: LearningTrack, isDone: (LearningStep) -> Bool) -> LearningStep {
        UpNext.first(in: track.steps, isDone: isDone) ?? track.steps[0]
    }

    /// What the big Start card opens: the first topic with an unfinished set, else the first topic.
    static func upNext(in tracks: [LearningTrack], isDone: (LearningStep) -> Bool) -> (track: LearningTrack, step: LearningStep)? {
        let track = tracks.first { track in track.steps.contains { !isDone($0) } } ?? tracks.first
        guard let track else { return nil }
        return (track, nextStep(in: track, isDone: isDone))
    }

    /// A set counts as done once every character in it has at least one star (the same rule
    /// as "Up next" on the set lists).
    static func isDone(_ step: LearningStep, bests: BestScores) -> Bool {
        bests.summary(for: step.glyphIDs).stars >= 1
    }

    // MARK: Chinese

    private typealias NumberSet = ChineseNumberSetSelector.NumberSet

    private static func step(_ set: NumberSet, _ title: String, env: AppEnvironment) -> LearningStep {
        LearningStep(id: "chinese.\(set.rawValue)", title: title, glyphIDs: set.createViewModel(env: env).glyphIDs)
    }

    private static func chineseTracks(env: AppEnvironment) -> [LearningTrack] {
        [
            LearningTrack(id: "chinese.numbers", title: "Numbers", symbol: "一", accent: .blue, steps: [
                step(.numbers1to10, "Numbers 1-10", env: env),
                step(.numbers11to19, "Numbers 11-19", env: env),
                step(.numbers20to30, "Numbers 20-30", env: env),
                step(.tensTo100, "Tens to 100", env: env),
                step(.numbers31to40, "Numbers 31-40", env: env),
                step(.numbers41to50, "Numbers 41-50", env: env),
                step(.numbers51to60, "Numbers 51-60", env: env),
                step(.numbers61to70, "Numbers 61-70", env: env),
                step(.numbers71to80, "Numbers 71-80", env: env),
                step(.numbers81to90, "Numbers 81-90", env: env),
                step(.numbers91to100, "Numbers 91-100", env: env),
                step(.largeNumbers, "Big numbers", env: env),
            ]),
            LearningTrack(id: "chinese.family", title: "Family", symbol: "妈", accent: .pink, steps: [
                step(.first100Family, "Family", env: env),
                step(.familyRelatives, "Grandparents", env: env),
            ]),
            LearningTrack(id: "chinese.people", title: "People", symbol: "人", accent: .orange, steps: [
                step(.bodyParts, "People", env: env),
                step(.pronouns, "Me and you", env: env),
                step(.verbs, "Doing words", env: env),
            ]),
            LearningTrack(id: "chinese.world", title: "World", symbol: "山", accent: .green, steps: [
                step(.nature, "Nature", env: env),
                step(.sizeDirection, "Big and small", env: env),
                step(.objects, "Animals and things", env: env),
                step(.commonWords, "More words", env: env),
            ]),
        ]
    }

    // MARK: Hiragana and Katakana

    private typealias KanaSet = KanaSetSelector.KanaSet

    /// Rows joined so the 46 characters fit in four cards, in the usual order.
    private static func kanaStep(_ rows: [KanaSet], hiragana: Bool, env: AppEnvironment) -> LearningStep {
        let ids = rows.flatMap { $0.createViewModel(env: env, isHiragana: hiragana).glyphIDs }
        let script = hiragana ? "hiragana" : "katakana"
        let key = rows.map { String(describing: $0) }.joined(separator: "+")
        return LearningStep(id: "\(script).\(key)", title: kanaRange(ids), glyphIDs: ids)
    }

    /// "あ to こ" from the first and last characters.
    private static func kanaRange(_ ids: [CharacterID]) -> String {
        guard let first = ids.first, let last = ids.last,
              let a = UnicodeScalar(UInt32(first.codepoint)), let b = UnicodeScalar(UInt32(last.codepoint)) else { return "" }
        return "\(Character(a)) to \(Character(b))"
    }

    private static func kanaTracks(hiragana: Bool, env: AppEnvironment) -> [LearningTrack] {
        let groups: [[KanaSet]] = [[.vowels, .kRow], [.sRow, .tRow], [.nRow, .hRow, .mRow], [.yRow, .rRow, .wRow]]
        let accents: [Color] = [.blue, .pink, .orange, .green]
        return groups.enumerated().map { index, rows in
            let step = kanaStep(rows, hiragana: hiragana, env: env)
            let symbol = step.glyphIDs.first.flatMap { UnicodeScalar(UInt32($0.codepoint)) }.map { String(Character($0)) } ?? ""
            return LearningTrack(id: step.id, title: step.title, symbol: symbol, accent: accents[index], steps: [step])
        }
    }
}

// MARK: - Watch, then draw

/// Where the Learn screen is for the character on the square.
enum LearnPhase: Equatable {
    /// The demo is drawing the strokes.
    case watching
    /// The demo has finished: the child's turn, starting at stroke `nextStroke` (0-based).
    case yourTurn(nextStroke: Int)
    /// Every stroke has been drawn: time to check.
    case allDrawn
    /// The character has no stroke data, so there is nothing to show or trace.
    case noStrokes

    static func current(strokeCount: Int, demoDone: Bool, drawnCount: Int) -> LearnPhase {
        if strokeCount == 0 { return .noStrokes }
        if !demoDone { return .watching }
        if drawnCount >= strokeCount { return .allDrawn }
        return .yourTurn(nextStroke: max(0, drawnCount))
    }
}

/// Fits a glyph's strokes into a square using the glyph's own bounding box, with 10% padding.
/// Shared by the demo animation, the tracing outline and the glowing start dot, so all three
/// line up on the drawing square.
struct GlyphFit {
    let scale: CGFloat
    let offset: CGPoint

    init?(points: [CGPoint], size: CGSize) {
        guard let minX = points.map(\.x).min(), let maxX = points.map(\.x).max(),
              let minY = points.map(\.y).min(), let maxY = points.map(\.y).max() else { return nil }
        let padding = size.width * 0.1
        let available = CGSize(width: size.width - padding * 2, height: size.height - padding * 2)
        let width = maxX - minX, height = maxY - minY
        let scaleX = width > 0 ? available.width / width : available.width
        let scaleY = height > 0 ? available.height / height : available.height
        scale = min(scaleX, scaleY)
        offset = CGPoint(x: size.width / 2 - (minX + maxX) / 2 * scale,
                         y: size.height / 2 - (minY + maxY) / 2 * scale)
    }

    init?(glyph: CharacterGlyph, size: CGSize) {
        self.init(points: glyph.strokes.flatMap { $0.points.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) } },
                  size: size)
    }

    func map(_ point: CGPoint) -> CGPoint {
        CGPoint(x: offset.x + point.x * scale, y: offset.y + point.y * scale)
    }

    /// Where stroke `index` starts on the square, or nil when there is no such stroke.
    static func startPoint(of index: Int, in glyph: CharacterGlyph, size: CGSize) -> CGPoint? {
        guard glyph.strokes.indices.contains(index), let first = glyph.strokes[index].points.first,
              let fit = GlyphFit(glyph: glyph, size: size) else { return nil }
        return fit.map(CGPoint(x: CGFloat(first.x), y: CGFloat(first.y)))
    }
}
