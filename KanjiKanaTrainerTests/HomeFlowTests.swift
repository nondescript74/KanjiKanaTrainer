import Foundation
import CoreGraphics
import Testing
@testable import KanjiKanaTrainer

/// Saves nothing; the home-screen tests only need the set lists, not saved practice.
@MainActor
private struct NoProgress: ProgressRepository {
    func record(glyph: CharacterGlyph, score: PracticeScore) throws {}
    func progress(for id: CharacterID) throws -> CharacterProgress? { nil }
    func allAttempts() throws -> [PracticeAttempt] { [] }
    func reset() throws {}
}

@MainActor
private func testEnv() -> AppEnvironment {
    AppEnvironment(glyphs: GlyphBundleRepository(), progress: NoProgress(), evaluator: DefaultAttemptEvaluator())
}

@MainActor
private func glyph(strokes: [[(Float, Float)]]) -> CharacterGlyph {
    CharacterGlyph(script: .hanzi, codepoint: 0x4E00, literal: "一", readings: [], meaning: [],
                   strokes: strokes.map { StrokePath(points: $0.map { StrokePoint(x: $0.0, y: $0.1, t: 0) }) },
                   difficulty: 1, components: nil)
}

/// Watch first, then the child's turn, stroke by stroke.
@MainActor
struct LearnPhaseTests {

    @Test func demoComesBeforeYourTurn() {
        #expect(LearnPhase.current(strokeCount: 3, demoDone: false, drawnCount: 0) == .watching)
        #expect(LearnPhase.current(strokeCount: 3, demoDone: true, drawnCount: 0) == .yourTurn(nextStroke: 0))
    }

    @Test func theGlowMovesToTheNextStroke() {
        #expect(LearnPhase.current(strokeCount: 3, demoDone: true, drawnCount: 1) == .yourTurn(nextStroke: 1))
        #expect(LearnPhase.current(strokeCount: 3, demoDone: true, drawnCount: 2) == .yourTurn(nextStroke: 2))
        #expect(LearnPhase.current(strokeCount: 3, demoDone: true, drawnCount: 3) == .allDrawn)
    }

    @Test func extraStrokesStillCountAsAllDrawn() {
        // Must-trip case: a child who scribbles more strokes than the character has.
        #expect(LearnPhase.current(strokeCount: 2, demoDone: true, drawnCount: 5) == .allDrawn)
    }

    @Test func noStrokeDataMeansNoGuide() {
        #expect(LearnPhase.current(strokeCount: 0, demoDone: true, drawnCount: 0) == .noStrokes)
        #expect(LearnPhase.current(strokeCount: 0, demoDone: false, drawnCount: 0) == .noStrokes)
    }

    @Test func animatorSaysWhenTheDemoIsDone() {
        let animator = StrokeAnimator()
        #expect(!animator.demoDone)
        // A character with no strokes has nothing to show, so the demo is over at once.
        animator.play(glyph(strokes: []), speakWhenDone: false)
        #expect(animator.demoDone)
        // Moving to another character hides the guide until its demo has played.
        animator.reset()
        #expect(!animator.demoDone)
        // Starting to draw over the demo ends it.
        animator.play(glyph(strokes: [[(0, 0), (1, 0)]]), speakWhenDone: false)
        #expect(!animator.demoDone)
        #expect(animator.isPlaying)
        animator.stop()
        #expect(animator.demoDone)
    }
}

/// Where the glowing start dot goes on the square.
@MainActor
struct GlyphFitTests {

    @Test func aStrokeStartsInsideTheSquare() throws {
        let g = glyph(strokes: [[(0.1, 0.5), (0.9, 0.5)], [(0.5, 0.1), (0.5, 0.9)]])
        let size = CGSize(width: 300, height: 300)
        let first = try #require(GlyphFit.startPoint(of: 0, in: g, size: size))
        let second = try #require(GlyphFit.startPoint(of: 1, in: g, size: size))
        for p in [first, second] {
            #expect((0...300).contains(p.x) && (0...300).contains(p.y))
        }
        // The horizontal stroke starts at the left padding, halfway down.
        #expect(abs(first.x - 30) < 0.001)
        #expect(abs(first.y - 150) < 0.001)
        // The vertical stroke starts at the top padding, in the middle.
        #expect(abs(second.x - 150) < 0.001)
        #expect(abs(second.y - 30) < 0.001)
    }

    @Test func noDotForAStrokeThatIsNotThere() {
        let g = glyph(strokes: [[(0, 0), (1, 1)]])
        #expect(GlyphFit.startPoint(of: 1, in: g, size: CGSize(width: 100, height: 100)) == nil)
        #expect(GlyphFit.startPoint(of: -1, in: g, size: CGSize(width: 100, height: 100)) == nil)
        #expect(GlyphFit(points: [], size: CGSize(width: 100, height: 100)) == nil)
    }
}

/// The four small cards and the Start card.
@MainActor
struct LearningPathTests {

    @Test func fourCardsForEveryScript() {
        let env = testEnv()
        for script in RootView.KanaScript.allCases {
            let tracks = LearningPath.tracks(for: script, env: env)
            #expect(tracks.count == 4, "\(script.rawValue)")
            #expect(tracks.allSatisfy { !$0.steps.isEmpty && !$0.title.isEmpty && !$0.symbol.isEmpty })
            let ids = tracks.flatMap(\.steps).map(\.id)
            #expect(Set(ids).count == ids.count, "\(script.rawValue): repeated set")
        }
    }

    @Test func everyCharacterOnTheHomeScreenDraws() async throws {
        // The demo has to draw and practice has to score for every character a card opens.
        let env = testEnv()
        let repo = GlyphBundleRepository()
        for script in RootView.KanaScript.allCases {
            for track in LearningPath.tracks(for: script, env: env) {
                for step in track.steps {
                    #expect(!step.glyphIDs.isEmpty, "\(step.id)")
                    for id in step.glyphIDs {
                        let g = try await repo.glyph(for: id)
                        #expect(!g.strokes.isEmpty, "\(step.id): \(g.literal) has no strokes")
                    }
                }
            }
        }
    }

    @Test func kanaCardsCoverAll46Once() {
        let env = testEnv()
        for script in [RootView.KanaScript.hiragana, .katakana] {
            let ids = LearningPath.tracks(for: script, env: env).flatMap(\.steps).flatMap(\.glyphIDs)
            #expect(ids.count == 46, "\(script.rawValue)")
            #expect(Set(ids.map(\.codepoint)).count == 46, "\(script.rawValue)")
        }
    }

    @Test func startOpensTheFirstUnfinishedSet() throws {
        let tracks = LearningPath.tracks(for: .chineseNumbers, env: testEnv())
        let numbers = tracks[0], family = tracks[1]

        // Nothing done yet: numbers, first set.
        var next = try #require(LearningPath.upNext(in: tracks) { _ in false })
        #expect(next.track.id == numbers.id)
        #expect(next.step.id == numbers.steps[0].id)

        // First numbers set done: the second one.
        let firstDone: Set<String> = [numbers.steps[0].id]
        next = try #require(LearningPath.upNext(in: tracks) { firstDone.contains($0.id) })
        #expect(next.step.id == numbers.steps[1].id)

        // All numbers done: on to family.
        let numbersDone = Set(numbers.steps.map(\.id))
        next = try #require(LearningPath.upNext(in: tracks) { numbersDone.contains($0.id) })
        #expect(next.track.id == family.id)
        #expect(next.step.id == family.steps[0].id)

        // Everything done: start again from the top.
        next = try #require(LearningPath.upNext(in: tracks) { _ in true })
        #expect(next.step.id == numbers.steps[0].id)
    }

    @Test func aTopicCardCarriesOnWhereItLeftOff() {
        let family = LearningPath.tracks(for: .chineseNumbers, env: testEnv())[1]
        #expect(LearningPath.nextStep(in: family) { _ in false }.id == family.steps[0].id)
        #expect(LearningPath.nextStep(in: family) { $0.id == family.steps[0].id }.id == family.steps[1].id)
        #expect(LearningPath.nextStep(in: family) { _ in true }.id == family.steps[0].id)
    }

    @Test func aSetIsDoneAtOneStarForEveryCharacter() {
        let step = LearningPath.tracks(for: .chineseNumbers, env: testEnv())[1].steps[0]
        let allButOne = step.glyphIDs.dropLast().map { (script: $0.script.rawValue, codepoint: $0.codepoint, total: 0.9) }
        #expect(!LearningPath.isDone(step, bests: BestScores(allButOne)))
        let all = step.glyphIDs.map { (script: $0.script.rawValue, codepoint: $0.codepoint, total: 0.6) }
        #expect(LearningPath.isDone(step, bests: BestScores(all)))
        let low = step.glyphIDs.map { (script: $0.script.rawValue, codepoint: $0.codepoint, total: 0.3) }
        #expect(!LearningPath.isDone(step, bests: BestScores(low)))
    }
}
