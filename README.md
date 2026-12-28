# Scale Chords (working title)

An iOS app that shows scales and chords on the neck of a guitar or bass, in any tuning.

Free and open source: no ads, no subscription, no account, no tracking. Works offline.

> **Status:** early development. The app shows scales and chords on the neck for all version 1
> instruments, in built-in tunings and your own. Tap the neck to hear a note, or play the whole
> scale or chord.

## Planned for version 1

- **Instruments:** 6-string guitar; 4, 5 and 6-string bass
- **Tunings:** standard, half step down, full step down, drop D (guitar and 4-string bass), and your own saved tunings
- **Scales:** major, natural, harmonic and melodic minor, modes, pentatonics, blues
- **Chords:** all chord tones across the neck
- **Fretboard:** frets 0–24, highlighted root, note or degree labels, left-handed view
- **Appearance:** light, dark, or following the system
- **Sound:** tap a note to hear it, or play the whole scale
- Reopens with the last instrument, tuning and scale

**Later:** playable chord fingerings, scale positions, chords within a scale, chord and scale
identification, capo, guitars with 7 or more strings, metronome.

## How it works

A tuning is a list of open-string pitches. The app calculates every note on the neck from the
tuning, the root and the scale or chord formula, so custom tunings need no special handling.

Notes are spelled correctly for their key: C natural minor is C D E♭ F G A♭ B♭, not
C D D♯ F G G♯ A♯.

## Project layout

| Path | Content |
|---|---|
| `ScaleChords/` | The SwiftUI app |
| `ScaleChordsTests/` | Tests for settings and sound |
| `ScaleChordsUITests/` | Taps through the main features |
| `Tools/extract_soundfont.py` | Makes the small SoundFont in the app from a full one |
| `Tools/draw_icon.swift` | Draws the app icon |
| `Packages/MusicTheory/` | Notes, scales, chords, tunings and fretboard mapping. No UI code, no dependencies |

## Development

Needs Xcode 27; runs on iOS 26 or later. Open `ScaleChords.xcodeproj`, pick a simulator and press
Run. For your own iPhone, first choose your team under *Signing & Capabilities*; you may also need
to change the bundle identifier to one of your own.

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
