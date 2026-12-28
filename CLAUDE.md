# Droptuned

iOS app showing scales and chords on guitar and bass necks in any tuning. See `README.md` for the
features and what is left for later. Folders, targets and the bundle identifier keep the working
title ScaleChords; changing the bundle identifier would lose saved tunings on the user's iPhone.

## Principles

- MIT licensed, no ads, no subscription, no account, no tracking, works offline.
- Only MIT-compatible code and assets. Check and record the licence of every sound or SoundFont.
- chord.rocks is inspiration only: do not copy its text, design or data.
- Avoid third-party dependencies; ask before adding one.

## Architecture

- SwiftUI, iOS 26+, Swift 6 language mode. Views plus a few `@Observable` models.
- `Packages/MusicTheory/` holds all theory logic. No UI or audio code goes in there.
- Everything on the neck is calculated from tuning + root + formula. Never hard-code positions
  or special-case an instrument by string count.
- `Tuning.strings` runs from the thickest string to the thinnest (index 0 = lowest).
- Show notes from a `ToneSet` with `Tone.name`, which is spelled for the key. Use
  `Pitch.name(preferring:)` only where there is no key, such as open-string labels.
- `Formula.id` is meant for saved settings: do not change existing ids.

- `NeckModel` owns the user's choices; `Settings` is saved as one JSON value in UserDefaults.
- Custom tunings are stored per instrument and chosen by name, so names must be unique within an
  instrument (built-ins included).
- Light/dark choice is separate, in `@AppStorage("appearance")`.
- `NeckModel.toneSet` is what the user picked, `shownToneSet` what the neck shows: the same, or one
  chord of the scale. Use the latter for anything on the neck or in playback.
- `Fretboard.handPositions(of:)` finds positions by rule (four frets, no tone left out), not from
  stored shapes. `HandPositionTests` compares them with known boxes.
- New fields in `Settings` must be optional, like `positionFret`, or saved choices are lost.
- `NotePlayer` plays `GuitarAndBass.sf2` through `AVAudioUnitSampler`. `Instrument.soundProgram`
  must match the presets extracted by `Tools/extract_soundfont.py`. `SoundTests` measures pitch
  and level offline; how it sounds has to be judged by the user.
- `NotePlayer` reads `tempo` and `isLooping` at every step, so both work while playing. It saves
  them itself, apart from `Settings`.
- While playing, use `NotePlayer.change(to:)` for new steps so the beat carries on; `play` starts over.
- `NeckScreen` holds what changes while playing; what is set up once belongs in `SettingsScreen`.
- `PlaybackBar` is one view, not separate toolbar items: iOS hides items that do not fit in a menu.
  Check layout changes on the narrowest simulator (iPhone 17e), in both orientations.
- `NeckView` draws the bare neck; `FretboardView` and `IdentifyScreen` fill in the notes.
- `SoundFontLicense.txt` must stay in the app bundle and reachable from the screen.
- Files in the three `ScaleChords*` folders join their target automatically; no need to
  edit the project file.

## GitHub

- `main` is protected: work on a branch and open a pull request. "Build and test" and "Audit
  workflows" must pass before merging; no approval is needed.
- CI skips the UI tests and `NotePlayerTests`, so run the full suite locally before a pull request.

## Project file and signing

- Team ID and bundle prefix come from `Config/Local.xcconfig` (ignored by git). Before committing,
  make sure no `DEVELOPMENT_TEAM` has appeared in `project.pbxproj`; Xcode adds it when a team is
  picked under Signing & Capabilities, and it then overrides the config file.
- The user usually has Xcode open. Change `project.pbxproj` on a copy, check it with `plutil -lint`
  and a build, then move it into place in one step.

## Tests

`cd Packages/MusicTheory && swift test` (Swift Testing). Work out expected values by hand; do not
paste the code's own output into a test.

App tests: `xcodebuild test -project ScaleChords.xcodeproj -scheme ScaleChords -destination
'platform=iOS Simulator,name=iPhone 18 Pro'`. Add `-only-testing:ScaleChordsTests` to skip the slower
UI tests.

With only the Command Line Tools (no Xcode), Swift 6.4.2 does not find the test macros. Add:

    swift test -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
