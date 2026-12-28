import AVFoundation
import MusicTheory
import Testing

@testable import ScaleChords

/// Renders notes without a speaker and measures what comes out.
struct SoundTests {
    private static let sampleRate = 44_100.0

    @Test(arguments: [
        (Instrument.guitar6, 38), (.guitar6, 40), (.guitar6, 64), (.guitar6, 88),
        (.guitar7, 33), (.guitar7, 35),
        (.bass5, 21), (.bass5, 23), (.bass4, 28), (.bass6, 48), (.bass6, 72),
    ])
    func soundsAtTheRightPitch(instrument: Instrument, midi: Int) throws {
        let samples = try render([midi], on: instrument)
        let expected = 440 * pow(2, Double(midi - 69) / 12)
        let cents = 1200 * log2(frequency(of: samples, near: expected) / expected)
        #expect(abs(cents) < 25, "\(cents) cents off")
    }

    @Test(arguments: [(Instrument.guitar6, [40, 44, 47, 50, 54]), (.bass5, [23, 27, 30, 33, 37])])
    func fiveNoteChordIsAudibleAndDoesNotClip(instrument: Instrument, chord: [Int]) throws {
        let peak = try render(chord, on: instrument).map(abs).max() ?? 0
        #expect(peak > 0.05 && peak < 1, "peak \(peak)")
    }

    @Test func clickIsShortAndDoesNotClip() throws {
        let buffer = ClickSound.buffer(frequency: 1_600)
        let channel = try #require(buffer.floatChannelData)[0]
        let samples = UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)).map(abs)
        #expect(samples.max()! > 0.3 && samples.max()! < 1)
        // Ending in the middle of a sound would crackle.
        #expect(samples.suffix(20).max()! < 0.01)
    }

    private func render(_ notes: [Int], on instrument: Instrument) throws -> [Float] {
        let engine = AVAudioEngine()
        let sampler = AVAudioUnitSampler()
        let format = try #require(
            AVAudioFormat(standardFormatWithSampleRate: Self.sampleRate, channels: 1))
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
        try engine.start()
        try NotePlayer.loadSound(of: instrument, into: sampler)
        notes.forEach { sampler.startNote(UInt8($0), withVelocity: 100, onChannel: 0) }

        var samples: [Float] = []
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096))
        while samples.count < Int(Self.sampleRate) {
            #expect(try engine.renderOffline(4096, to: buffer) == .success)
            let channel = try #require(buffer.floatChannelData)[0]
            samples += UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength))
        }
        engine.stop()
        return samples
    }

    /// Autocorrelation within three semitones of the expected pitch, after the pluck has settled.
    private func frequency(of samples: [Float], near expected: Double) -> Double {
        let window = Array(samples[8_000..<20_000])
        let period = Self.sampleRate / expected
        let lags = Int(period * 0.84)...Int((period * 1.19).rounded(.up))
        func correlation(_ lag: Int) -> Double {
            var sum = 0.0, energyA = 0.0, energyB = 0.0
            for i in 0..<(window.count - lags.upperBound - 1) {
                let a = Double(window[i]), b = Double(window[i + lag])
                sum += a * b
                energyA += a * a
                energyB += b * b
            }
            return sum / (energyA * energyB).squareRoot()
        }
        let best = lags.max { correlation($0) < correlation($1) }!
        // Refine between whole samples with a parabola through the peak.
        let (left, mid, right) = (correlation(best - 1), correlation(best), correlation(best + 1))
        let shift = (left - right) / (2 * (left - 2 * mid + right))
        return Self.sampleRate / (Double(best) + shift)
    }
}
