import Foundation

extension VocoderPreset {
    static let allPresets: [VocoderPreset] = [
        // 3 PERSONNAGES GRATUITS (AVEC PUB VIDÉO AVANT APPEL)
        VocoderPreset(name: "Femme", characterSymbol: "figure.stand.dress", isPro: false, waveform: .triangle, carrierFreq: 215, pitchShift: 350, formantShift: 1.44, dryWetMix: 0.0, distortion: 0, reverbMix: 10, filterCutoff: 12000, resonance: 3),
        VocoderPreset(name: "Homme", characterSymbol: "figure.stand", isPro: false, waveform: .triangle, carrierFreq: 95, pitchShift: -360, formantShift: 0.68, dryWetMix: 0.0, distortion: 0, reverbMix: 10, filterCutoff: 7000, resonance: 4),
        VocoderPreset(name: "Studio", characterSymbol: "music.mic", isPro: false, waveform: .triangle, carrierFreq: 140, pitchShift: 0, formantShift: 1.02, dryWetMix: 0.0, distortion: 0, reverbMix: 32, filterCutoff: 13500, resonance: 3),
        
        // 9 PERSONNAGES PRO (1,00 €/MOIS, PUB VIDÉO OU CODE ADMIN "K2000")
        VocoderPreset(name: "Enfant", characterSymbol: "figure.child", isPro: true, waveform: .triangle, carrierFreq: 285, pitchShift: 630, formantShift: 1.66, dryWetMix: 0.0, distortion: 0, reverbMix: 12, filterCutoff: 13000, resonance: 3),
        VocoderPreset(name: "Monstre", characterSymbol: "theatermasks.fill", isPro: true, waveform: .sawtooth, carrierFreq: 68, pitchShift: -690, formantShift: 0.56, dryWetMix: 0.0, distortion: 5, reverbMix: 20, filterCutoff: 4800, resonance: 5),
        VocoderPreset(name: "Robot", characterSymbol: "cpu.fill", isPro: true, waveform: .square, carrierFreq: 90, pitchShift: -90, formantShift: 0.85, dryWetMix: 0.45, distortion: 0, reverbMix: 18, filterCutoff: 5400, resonance: 7),
        VocoderPreset(name: "Daft", characterSymbol: "waveform", isPro: true, waveform: .sawtooth, carrierFreq: 110, pitchShift: 0, formantShift: 0.95, dryWetMix: 0.52, distortion: 0, reverbMix: 24, filterCutoff: 6200, resonance: 6),
        VocoderPreset(name: "Radio", characterSymbol: "antenna.radiowaves.left.and.right", isPro: true, waveform: .square, carrierFreq: 150, pitchShift: 30, formantShift: 1.05, dryWetMix: 0.0, distortion: 20, reverbMix: 0, filterCutoff: 2600, resonance: 9),
        VocoderPreset(name: "Alien", characterSymbol: "sparkles", isPro: true, waveform: .pulse, carrierFreq: 190, pitchShift: 420, formantShift: 1.50, dryWetMix: 0.35, distortion: 0, reverbMix: 28, filterCutoff: 9000, resonance: 8),
        VocoderPreset(name: "Cyber", characterSymbol: "bolt.fill", isPro: true, waveform: .sawtooth, carrierFreq: 115, pitchShift: 180, formantShift: 1.15, dryWetMix: 0.22, distortion: 0, reverbMix: 26, filterCutoff: 8800, resonance: 5),
        VocoderPreset(name: "Rap", characterSymbol: "hare.fill", isPro: true, waveform: .triangle, carrierFreq: 260, pitchShift: 760, formantShift: 1.60, dryWetMix: 0.0, distortion: 0, reverbMix: 18, filterCutoff: 13000, resonance: 3),
        VocoderPreset(name: "Ancien", characterSymbol: "figure.walk", isPro: true, waveform: .triangle, carrierFreq: 110, pitchShift: -190, formantShift: 0.84, dryWetMix: 0.0, distortion: 4, reverbMix: 8, filterCutoff: 4200, resonance: 4)
    ]
}
