//
//  HomeCards.swift
//  KanjiKanaTrainer
//
//  Pieces of the simple home screen and of the "your turn" guidance on the Learn screen
//  (2026-12-13).
//

import SwiftUI

// MARK: - Home cards

/// The one big card: opens the next set to learn.
struct StartCard: View {
    /// What it opens, e.g. "Numbers 1-10".
    let stepTitle: String
    let symbol: String

    var body: some View {
        HStack(spacing: 20) {
            Text(symbol)
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 96, height: 96)
                .background(Circle().fill(.white.opacity(0.2)))
            VStack(alignment: .leading, spacing: 6) {
                Label("Start", systemImage: "play.fill")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(.white)
                Text(stepTitle)
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 170)
        .background(
            LinearGradient(colors: [Color.blue, Color.green.opacity(0.8)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Start, \(stepTitle)")
    }
}

/// One of the four small topic cards under Start.
struct TopicCard: View {
    let track: LearningTrack
    /// Stars of the set this card opens next (0 to 3).
    var stars: Int = 0

    var body: some View {
        VStack(spacing: 6) {
            Text(track.symbol)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(track.accent)
            Text(track.title)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            StarsView(stars: stars)
        }
        .frame(maxWidth: .infinity, minHeight: 130)
        .background {
            RoundedRectangle(cornerRadius: 20)
                .fill(track.accent.opacity(0.12))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(track.accent.opacity(0.3), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(track.title)
    }
}

// MARK: - Your turn

/// "Your turn" shown over the drawing square once the demo has finished.
struct YourTurnBubble: View {
    var body: some View {
        Label("Your turn! Start at the glowing dot", systemImage: "hand.point.up.left.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(Color.orange))
            .shadow(color: .orange.opacity(0.4), radius: 6)
            .accessibilityLabel("Your turn. Start at the glowing dot.")
    }
}

/// A light glow along the next stroke to draw and a softly pulsing dot where it starts.
struct StartGlow: View {
    let glyph: CharacterGlyph
    let strokeIndex: Int
    let size: CGSize
    @State private var pulse = false

    var body: some View {
        ZStack {
            if glyph.strokes.indices.contains(strokeIndex) {
                GlyphStrokeCanvas(glyph: glyph,
                                  strokes: [GlyphStrokeCanvas.allStrokes(of: glyph)[strokeIndex]],
                                  color: .yellow.opacity(0.35), lineWidth: 18)
            }
            if let start = GlyphFit.startPoint(of: strokeIndex, in: glyph, size: size) {
                Circle()
                    .fill(Color.orange)
                    .frame(width: 22, height: 22)
                    .shadow(color: .yellow, radius: pulse ? 14 : 4)
                    .scaleEffect(pulse ? 1.25 : 0.9)
                    .opacity(pulse ? 0.95 : 0.55)
                    .position(start)
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        StartCard(stepTitle: "Numbers 1-10", symbol: "一")
        HStack {
            TopicCard(track: LearningTrack(id: "a", title: "Numbers", symbol: "一", accent: .blue, steps: []), stars: 2)
            TopicCard(track: LearningTrack(id: "b", title: "Family", symbol: "妈", accent: .pink, steps: []))
        }
        YourTurnBubble()
    }
    .padding()
}
