import Foundation

enum VocoderSubMenu: String, CaseIterable, Identifiable {
    case characters = "VOIX"
    case dsp = "VOCODEUR"
    case routing = "AUDIO"
    case proAdmin = "PRO / ADMIN"
    
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .characters: return "person.2.fill"
        case .dsp: return "dial.medium.fill"
        case .routing: return "waveform.path.ecg"
        case .proAdmin: return "key.fill"
        }
    }
}

enum CarrierWaveform: String, CaseIterable, Identifiable {
    case sawtooth = "SAW"
    case square = "SQR"
    case triangle = "TRI"
    case pulse = "PLS"
    case noise = "NSE"
    
    var id: String { rawValue }
}

struct VocoderPreset: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let characterSymbol: String
    let isPro: Bool
    let waveform: CarrierWaveform
    let carrierFreq: Float
    let pitchShift: Float
    let formantShift: Float
    let dryWetMix: Float
    let distortion: Float
    let reverbMix: Float
    let filterCutoff: Float
    let resonance: Float
}
