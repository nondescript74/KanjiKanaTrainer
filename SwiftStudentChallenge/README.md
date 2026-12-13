# Swift Student Challenge version

This folder holds the Swift Student Challenge app playground for KanjiKanaTrainer, so there is one repo
and one app. The everyday app (the Xcode project at the top of this repo) is the source of truth; the
playground is the short version made from it when a submission is needed.

| What | Where |
|---|---|
| App playground (3-minute guided flow: watch 人, write 人, fix a mistake on 大, write 木 without a guide) | `KanjiKanaTrainer.swiftpm/` (its own README and CREDITS inside) |
| Simulator screenshots of the playground | `shots/` |

Copied unchanged from `nondescript74/KanjiKanaTrainer-SSC` `main` at `04aefdb` (2026-12-13). That repo's
app copy (`app-build/`) matched this repo at `cd5eb92` (Nov 1); everything since (number game, family tree,
iPhone fit, Learn screen) was made here, so nothing else needed to come across.

## It is not part of the app build

The Xcode project only compiles the folders it names (`Engagement`, `Environment`, `Feedback`, `Docs`, the
test folders) and the files listed in it. This folder is not listed, so the app and Xcode Cloud ignore it.

## Making the submission version, when it's needed

1. Bring any app changes worth showing into `KanjiKanaTrainer.swiftpm/` (it has its own copies of the
   scoring and drawing code).
2. Open it in Swift Playground 4.7 or later, or Xcode 27 or later, and run it end to end in under 3 minutes,
   offline.
3. Zip `KanjiKanaTrainer.swiftpm` and submit it.

## 2027 rules to check before submitting (Apple, read 2026-12-13)

From [Eligibility and requirements](https://developer.apple.com/swift-student-challenge/eligibility/) and the
[2027 terms](https://developer.apple.com/swift-student-challenge/policy/):

- Due Sunday, February 28, 2027, 11:59 p.m. PST. One app per person.
- An Xcode app or a Swift Playground app playground, in a ZIP up to 500 MB. Any Apple platform is allowed for 2027.
- Built with and runs on Xcode 27 or Swift Playground 4.7 or later. The note in `Package.swift` says the same; the playground still needs a test run in Swift Playground 4.7.
- Experienced in three minutes, works offline, all content in English.
- The entrant must be a student (or in a STEM organization's curriculum, or a recent graduate) and not
  employed full time as a developer. The app must be "created entirely by you as an individual".
- AI tools may help with specific tasks only if all use is fully disclosed.
- Third-party code and data (hanzi-writer-data, KanjiVG) need credit and an explanation of why they were used.
