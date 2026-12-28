# Droptuned

Open source scales and chords for guitar and bass, in any tuning. An iOS app with no ads, no
subscription, no account and no tracking. It works offline.

<img src="docs/screenshot.png" width="300" alt="C natural minor on a 5-string bass tuned a full step down, showing one hand position">

> **Status:** early development. Not on the App Store; you build it yourself with Xcode.

## Features

- **Instruments:** 6 and 7-string guitar; 4, 5 and 6-string bass
- **Tunings:** standard, half step down, full step down, drop D (6-string guitar and 4-string bass),
  drop A (7-string guitar), and your own
- **Scales:** major, natural, harmonic and melodic minor, modes, pentatonics, blues
- **Chords:** 20 chord types, plus the triads and seventh chords of every scale
- **Positions:** the whole neck, or one hand position at a time, including the pentatonic boxes
- **Sound:** tap a note to hear it, or play a scale, chord or position with adjustable tempo and
  loop; the playing note lights up
- **Display:** frets 0–24, note or degree labels, left-handed view, light and dark

**Ideas for later:** playable chord fingerings, three-notes-per-string positions, chord and scale
identification, capo, guitars with 8 or more strings, metronome.

## How it works

A tuning is a list of open-string pitches. The app calculates every note on the neck from the
tuning, the root and the scale or chord formula, so custom tunings need no special handling.

Notes are spelled correctly for their key: C natural minor is C D E♭ F G A♭ B♭, not
C D D♯ F G G♯ A♯.

## Project layout

The Xcode project still carries the working title, Scale Chords.

| Path | Content |
|---|---|
| `ScaleChords/` | The SwiftUI app |
| `ScaleChordsTests/` | Tests for settings and sound |
| `ScaleChordsUITests/` | Taps through the main features |
| `Config/` | Signing settings, with a template for your own |
| `Tools/extract_soundfont.py` | Makes the small SoundFont in the app from a full one |
| `Tools/draw_icon.swift` | Draws the app icon |
| `Packages/MusicTheory/` | Notes, scales, chords, tunings and fretboard mapping. No UI code, no dependencies |

## Development

Needs Xcode 27; runs on iOS 26 or later. Open `ScaleChords.xcodeproj`, pick a simulator and press
Run.

To run it on your own iPhone, copy the signing template and enter your team ID and a bundle
identifier prefix of your own:

```bash
cp Config/Local.xcconfig.example Config/Local.xcconfig
```

To be warned before you commit a team ID, also run `git config core.hooksPath .githooks`.

Git ignores `Local.xcconfig`. Set the team there rather than under *Signing & Capabilities*, which
would write it into the project file.

App tests run with Cmd-U in Xcode. Run the theory tests with:

```bash
cd Packages/MusicTheory
swift test
```

## License

The code is [MIT](LICENSE) licensed.

The guitar and bass sounds come from MuseScore General 0.2, also under the MIT license; see
[SoundFontLicense.txt](ScaleChords/Sounds/SoundFontLicense.txt) for its authors and terms. To
rebuild the file, download `MuseScore_General.sf2` from
<https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/> and run:

```bash
python3 Tools/extract_soundfont.py MuseScore_General.sf2 ScaleChords/Sounds/GuitarAndBass.sf2 27 33
```
