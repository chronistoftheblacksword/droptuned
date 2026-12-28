# Droptuned

[![CI](https://github.com/chronistoftheblacksword/droptuned/actions/workflows/ci.yml/badge.svg)](https://github.com/chronistoftheblacksword/droptuned/actions/workflows/ci.yml)

Scales and chords for guitar and bass, in any tuning. Droptuned is an open source iPhone and iPad
app with no ads, no subscription, no account and no tracking. It works offline.

<img src="docs/screenshot.png" width="300" alt="C natural minor on a 5-string bass tuned a full step down. One hand position is highlighted, the other notes are dimmed.">

Pick your instrument, tuning, root and scale, and see every note on the neck. Then narrow it down to
one hand position, set a tempo and practise along with the loop.

## Features

- **Any tuning.** Standard, half and full step down and drop tunings are built in. Add your own for
  6 and 7-string guitar and 4, 5 and 6-string bass.
- **Scales and chords.** 13 scales, including modes, pentatonics and blues, and 20 chord types.
- **Hand positions.** Step along the neck one position at a time, including the five pentatonic
  boxes, or play seven-note scales with three notes per string.
- **Chords in a scale.** See which triads and seventh chords fit, and tap one to show it in the same
  place on the neck.
- **Playback.** Tap a note to hear it, or loop a scale, chord or position at 40 to 300 BPM, with
  metronome and count-in. The playing note lights up. Mute the notes to play them yourself.
- **Identify.** Tap notes on the neck to find out which chords and scales they belong to.
- **All notes.** Look up every note on the neck in your tuning.
- **Correct note names.** C minor has an E♭, not a D♯.
- **Your view.** Note names or degrees, left-handed neck, light or dark, and a full-width neck in
  landscape.

## Install

Droptuned is not on the App Store. To build it, you need a Mac with Xcode 27 and, for a real device,
iOS 26 or later.

1. Clone the repository and open `ScaleChords.xcodeproj`. The project still carries the working
   title.
2. Choose a simulator and press Run.

To run it on your own iPhone, a free Apple account is enough, but you have to reinstall the app every
7 days. Create your signing settings first:

```bash
cp Config/Local.xcconfig.example Config/Local.xcconfig
```

Enter your team ID and a bundle identifier prefix of your own in the new file. Git ignores it. Do not
choose a team under *Signing & Capabilities*, because Xcode would write it into the project file.

## Development

| Path | Content |
|---|---|
| `Packages/MusicTheory/` | Notes, scales, chords, tunings and hand positions. No UI code |
| `ScaleChords/` | The SwiftUI app |
| `ScaleChordsTests/` | Tests for settings and sound |
| `ScaleChordsUITests/` | Taps through the main features |
| `Config/` | Signing settings and a template for your own |
| `Tools/` | Scripts that made the app icon and the SoundFont |

There are no third-party code dependencies. A tuning is a list of open-string pitches, and the app
calculates everything on the neck from it, including the hand positions. Custom tunings therefore
need no special handling.

Run all app tests in Xcode with Cmd-U, and the music theory tests with:

```bash
cd Packages/MusicTheory && swift test
```

If you plan to commit, turn on the hook that keeps your team ID out of the project file:

```bash
git config core.hooksPath .githooks
```

Bug reports and ideas are welcome as issues. Some ideas so far: chord fingerings, capo, 8-string
guitar.

## License

The code is [MIT](LICENSE) licensed.

The guitar and bass sounds come from MuseScore General 0.2 by Frank Wen, Michael Cowgill and
S. Christian Collins, also under the MIT license. See
[SoundFontLicense.txt](ScaleChords/Sounds/SoundFontLicense.txt) for the full notices.

<details>
<summary>Rebuilding the SoundFont</summary>

Download `MuseScore_General.sf2` from
<https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/> and run:

```bash
python3 Tools/extract_soundfont.py MuseScore_General.sf2 ScaleChords/Sounds/GuitarAndBass.sf2 27 33
```

</details>
