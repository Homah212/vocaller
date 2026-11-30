import Foundation
import Combine
import AVFoundation
import CoreAudio
import Accelerate

struct AudioDeviceItem: Identifiable, Hashable {
    let id: AudioDeviceID
    let name: String
}

class VocoderAudioEngine: ObservableObject {
    private var engine = AVAudioEngine()
    private var inputMixer = AVAudioMixerNode()
    private var timePitchNode = AVAudioUnitTimePitch()
    private var eqNode = AVAudioUnitEQ(numberOfBands: 4)
    private var distortionNode = AVAudioUnitDistortion()
    private var reverbNode = AVAudioUnitReverb()
    private var mainOutMixer = AVAudioMixerNode()
    private var streamSourceNode: AVAudioSourceNode?
    
    private var filePlayerNode = AVAudioPlayerNode()
    @Published var importedAudioURL: URL?
    @Published var isPlayingImportedFile = false
    
    @Published var isRunning = false
    @Published var permissionDenied = false
    @Published var isRecordingVoice = false
    @Published var audioLevel: Float = 0.0
    @Published var dbLevel: Float = -60.0
    @Published var currentPreset: VocoderPreset = VocoderPreset.allPresets.first!
    
    @Published var noiseReductionEnabled: Bool = true
    @Published var noiseGateThreshold: Float = 0.008
    @Published var muteOutput: Bool = false {
        didSet { mainOutMixer.outputVolume = muteOutput ? 0.0 : 1.0 }
    }
    
    @Published var inputDevices: [AudioDeviceItem] = []
    @Published var outputDevices: [AudioDeviceItem] = []
    @Published var selectedInputID: AudioDeviceID = 0
    @Published var selectedOutputID: AudioDeviceID = 0
    
    @Published var waveform: CarrierWaveform = .triangle
    @Published var carrierFrequency: Float = 215.0 { didSet { updateDSP() } }
    @Published var pitchShift: Float = 350.0 { didSet { updateDSP() } }
    @Published var formantShift: Float = 1.44 { didSet { updateDSP() } }
    @Published var dryWetMix: Float = 0.0 { didSet { updateDSP() } }
    @Published var distortionAmount: Float = 0.0 { didSet { updateDSP() } }
    @Published var reverbMix: Float = 10.0 { didSet { updateDSP() } }
    @Published var filterCutoff: Float = 12000.0 { didSet { updateDSP() } }
    @Published var resonance: Float = 3.0 { didSet { updateDSP() } }
    
    private let ringCapacity = 32768
    private let ringBuffer: UnsafeMutablePointer<Float> = {
        let ptr = UnsafeMutablePointer<Float>.allocate(capacity: 32768)
        ptr.initialize(repeating: 0.0, count: 32768)
        return ptr
    }()
    private var writeIndex = 0
    private var readIndex = 0
    private var currentGateGain: Float = 0.0
    private var hpPrevIn: Float = 0.0
    private var hpPrevOut: Float = 0.0
    
    private var phase: Float = 0.0
    private var recordedFile: AVAudioFile?
    @Published var lastRecordedAudioURL: URL?
    
    init() {
        refreshAudioDevices()
        if let firstCall = VocoderPreset.allPresets.first {
            applyPreset(firstCall)
        }
    }
    
    deinit {
        ringBuffer.deallocate()
    }
    func refreshAudioDevices() {
        var propAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &propAddress, 0, nil, &dataSize)
        let deviceCount = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        guard deviceCount > 0 else { return }
        
        var deviceIDs = [AudioDeviceID](repeating: 0, count: deviceCount)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &propAddress, 0, nil, &dataSize, &deviceIDs)
        
        var inputs: [AudioDeviceItem] = []
        var outputs: [AudioDeviceItem] = []
        
        for id in deviceIDs where id != 0 {
            let name = getDeviceName(deviceID: id)
            if hasStreams(deviceID: id, scope: kAudioDevicePropertyScopeInput) {
                inputs.append(AudioDeviceItem(id: id, name: name))
            }
            if hasStreams(deviceID: id, scope: kAudioDevicePropertyScopeOutput) {
                outputs.append(AudioDeviceItem(id: id, name: name))
            }
        }
        
        DispatchQueue.main.async {
            self.inputDevices = inputs
            self.outputDevices = outputs
            if self.selectedInputID == 0, let firstIn = inputs.first(where: { !$0.name.contains("BlackHole") }) ?? inputs.first {
                self.selectedInputID = firstIn.id
            }
            if self.selectedOutputID == 0, let firstOut = outputs.first(where: { $0.name.contains("BlackHole") }) ?? outputs.first {
                self.selectedOutputID = firstOut.id
            }
        }
    }
    
    func applySelectedSystemDevices() {
        if selectedInputID != 0 {
            var id = selectedInputID
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioHardwarePropertyDefaultInputDevice,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &id)
        }
        if selectedOutputID != 0 {
            var id = selectedOutputID
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &id)
        }
    }
    private func getDeviceName(deviceID: AudioDeviceID) -> String {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceNameCFString,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var name: CFString = "" as CFString
        var size = UInt32(MemoryLayout<CFString>.size)
        AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &name)
        return name as String
    }
    
    private func hasStreams(deviceID: AudioDeviceID, scope: AudioObjectPropertyScope) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreams,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        AudioObjectGetPropertyDataSize(deviceID, &address, 0, nil, &size)
        return size > 0
    }
    
    func applyPreset(_ preset: VocoderPreset) {
        currentPreset = preset
        waveform = preset.waveform
        carrierFrequency = preset.carrierFreq
        pitchShift = preset.pitchShift
        formantShift = preset.formantShift
        dryWetMix = preset.dryWetMix
        distortionAmount = preset.distortion
        reverbMix = preset.reverbMix
        filterCutoff = preset.filterCutoff
        resonance = preset.resonance
        updateDSP()
    }
    
    func updateDSP() {
        timePitchNode.pitch = pitchShift
        timePitchNode.rate = 1.0
        timePitchNode.overlap = 32.0
        
        distortionNode.wetDryMix = distortionAmount
        reverbNode.wetDryMix = reverbMix
        eqNode.globalGain = 2.5
        
        let bands = eqNode.bands
        if let hp = bands.first {
            hp.filterType = .highPass
            hp.frequency = formantShift > 1.1 ? 140.0 : 95.0
            hp.bypass = false
        }
        if let chest = bands.dropFirst().first {
            chest.filterType = .parametric
            chest.frequency = 240.0
            chest.bandwidth = 1.2
            chest.gain = formantShift > 1.1 ? -7.0 : (formantShift < 0.9 ? 7.0 : 1.5)
            chest.bypass = false
        }
        if let formant = bands.dropFirst(2).first {
            formant.filterType = .parametric
            formant.frequency = 1800.0 * formantShift
            formant.bandwidth = 1.3
            formant.gain = (formantShift - 1.0) * 16.0
            formant.bypass = false
        }
        if let air = bands.last {
            air.filterType = .lowPass
            air.frequency = filterCutoff
            air.gain = resonance
            air.bypass = false
        }
    }
    
    func startEngine() {
        guard !isRunning else { return }
        
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if granted {
                    self.permissionDenied = false
                    self.applySelectedSystemDevices()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        self.buildAndStartGraph()
                    }
                } else {
                    self.permissionDenied = true
                    print("Permission micro refusée dans Réglages Système.")
                }
            }
        }
    }
    private func buildAndStartGraph() {
        engine = AVAudioEngine()
        inputMixer = AVAudioMixerNode()
        timePitchNode = AVAudioUnitTimePitch()
        eqNode = AVAudioUnitEQ(numberOfBands: 4)
        distortionNode = AVAudioUnitDistortion()
        distortionNode.loadFactoryPreset(.speechRadioTower)
        reverbNode = AVAudioUnitReverb()
        reverbNode.loadFactoryPreset(.smallRoom)
        mainOutMixer = AVAudioMixerNode()
        filePlayerNode = AVAudioPlayerNode()
        updateDSP()
        
        ringBuffer.initialize(repeating: 0.0, count: ringCapacity)
        writeIndex = 0
        readIndex = 0
        currentGateGain = 0.0
        hpPrevIn = 0.0
        hpPrevOut = 0.0
        
        let inputNode = engine.inputNode
        let mainMixer = engine.mainMixerNode
        
        let inFormat = inputNode.outputFormat(forBus: 0)
        let outFormat = mainMixer.outputFormat(forBus: 0)
        let inRate = inFormat.sampleRate > 0 ? inFormat.sampleRate : 44100.0
        let outRate = outFormat.sampleRate > 0 ? outFormat.sampleRate : 48000.0
        
        guard inFormat.channelCount > 0,
              let stereoOutFormat = AVAudioFormat(standardFormatWithSampleRate: outRate, channels: 2) else {
            print("Erreur: périphérique audio d'entrée ou sortie invalide.")
            return
        }
        
        let rateRatio = inRate / outRate
        var fractionalPos: Double = 0.0
        var lastSample: Float = 0.0
        
        let sourceNode = AVAudioSourceNode(format: stereoOutFormat) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let count = Int(frameCount)
            
            for frame in 0..<count {
                fractionalPos += rateRatio
                while fractionalPos >= 1.0 {
                    fractionalPos -= 1.0
                    if self.readIndex != self.writeIndex {
                        lastSample = self.ringBuffer[self.readIndex]
                        self.readIndex = (self.readIndex + 1) % self.ringCapacity
                    }
                }
                for buffer in ablPointer {
                    let buf = UnsafeMutableBufferPointer<Float>(buffer)
                    if frame < buf.count {
                        buf[frame] = lastSample
                    }
                }
            }
            return noErr
        }
        self.streamSourceNode = sourceNode
        
        engine.attach(sourceNode)
        engine.attach(filePlayerNode)
        engine.attach(inputMixer)
        engine.attach(timePitchNode)
        engine.attach(eqNode)
        engine.attach(distortionNode)
        engine.attach(reverbNode)
        engine.attach(mainOutMixer)
        
        engine.connect(sourceNode, to: inputMixer, format: stereoOutFormat)
        engine.connect(filePlayerNode, to: inputMixer, format: nil)
        engine.connect(inputMixer, to: timePitchNode, format: stereoOutFormat)
        engine.connect(timePitchNode, to: eqNode, format: stereoOutFormat)
        engine.connect(eqNode, to: distortionNode, format: stereoOutFormat)
        engine.connect(distortionNode, to: reverbNode, format: stereoOutFormat)
        engine.connect(reverbNode, to: mainOutMixer, format: stereoOutFormat)
        engine.connect(mainOutMixer, to: mainMixer, format: nil)
        
        mainOutMixer.outputVolume = muteOutput ? 0.0 : 1.0
        mainMixer.outputVolume = 1.0
        let srFloat = Float(inRate)
        inputNode.installTap(onBus: 0, bufferSize: 256, format: inFormat) { [weak self] buffer, _ in
            guard let self = self, let ptr = buffer.floatChannelData?.pointee else { return }
            let frameLength = Int(buffer.frameLength)
            guard frameLength > 0 else { return }
            
            var rms: Float = 0.0
            vDSP_rmsqv(ptr, 1, &rms, vDSP_Length(frameLength))
            
            let rawDb = rms > 0.00001 ? 20.0 * log10(rms * 2.2) : -60.0
            let clampedDb = max(-60.0, min(0.0, rawDb))
            let normalizedLevel = (clampedDb + 60.0) / 60.0
            
            let effectiveThreshold = self.noiseReductionEnabled ? self.noiseGateThreshold : 0.0001
            let targetGain: Float = rms >= effectiveThreshold ? 1.35 : 0.0
            let smoothing: Float = targetGain > self.currentGateGain ? 0.48 : 0.07
            self.currentGateGain += smoothing * (targetGain - self.currentGateGain)
            
            let phaseIncrement = (2.0 * Float.pi * self.carrierFrequency) / srFloat
            
            for i in 0..<frameLength {
                var rawSample = ptr[i]
                if self.noiseReductionEnabled {
                    let hp = 0.985 * (self.hpPrevOut + rawSample - self.hpPrevIn)
                    self.hpPrevIn = rawSample
                    self.hpPrevOut = hp
                    rawSample = hp
                }
                
                let clean = rawSample * self.currentGateGain
                var finalSample = clean
                
                if self.dryWetMix > 0.01 {
                    let normPhase = self.phase / (2.0 * Float.pi)
                    var carrier: Float = 1.0
                    switch self.waveform {
                    case .sawtooth: carrier = 2.0 * normPhase - 1.0
                    case .square: carrier = normPhase < 0.5 ? 1.0 : -1.0
                    case .triangle: carrier = 4.0 * abs(normPhase - 0.5) - 1.0
                    case .pulse: carrier = normPhase < 0.25 ? 1.0 : -1.0
                    case .noise: carrier = Float.random(in: -1.0...1.0)
                    }
                    self.phase += phaseIncrement
                    if self.phase >= 2.0 * Float.pi { self.phase -= 2.0 * Float.pi }
                    
                    let vocoded = (clean * carrier * 1.4) + (carrier * normalizedLevel * 0.35)
                    finalSample = clean * (1.0 - self.dryWetMix) + vocoded * self.dryWetMix
                }
                
                let limited = tanh(finalSample)
                self.ringBuffer[self.writeIndex] = max(-0.96, min(0.96, limited))
                self.writeIndex = (self.writeIndex + 1) % self.ringCapacity
            }
            
            DispatchQueue.main.async {
                if !self.isPlayingImportedFile {
                    self.audioLevel = normalizedLevel
                    self.dbLevel = clampedDb
                }
            }
        }
        
        reverbNode.installTap(onBus: 0, bufferSize: 1024, format: stereoOutFormat) { [weak self] buffer, _ in
            guard let self = self else { return }
            if self.isRecordingVoice, let file = self.recordedFile {
                try? file.write(from: buffer)
            }
            if self.isPlayingImportedFile, let ptr = buffer.floatChannelData?.pointee {
                let len = Int(buffer.frameLength)
                var rms: Float = 0.0
                vDSP_rmsqv(ptr, 1, &rms, vDSP_Length(len))
                let rawDb = rms > 0.00001 ? 20.0 * log10(rms * 2.2) : -60.0
                let clampedDb = max(-60.0, min(0.0, rawDb))
                DispatchQueue.main.async {
                    self.audioLevel = (clampedDb + 60.0) / 60.0
                    self.dbLevel = clampedDb
                }
            }
        }
        
        do {
            try engine.start()
            isRunning = true
        } catch {
            print("Erreur démarrage moteur audio Mac: \(error)")
        }
    }
    
    func stopEngine() {
        stopImportedAudio()
        engine.inputNode.removeTap(onBus: 0)
        reverbNode.removeTap(onBus: 0)
        engine.stop()
        isRunning = false
        audioLevel = 0.0
        dbLevel = -60.0
    }
    
    func restartIfRunning() {
        applySelectedSystemDevices()
        if isRunning {
            stopEngine()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                self.buildAndStartGraph()
            }
        }
    }
    
    func togglePlayImportedFile() {
        guard let url = importedAudioURL else { return }
        if isPlayingImportedFile { stopImportedAudio(); return }
        if !isRunning { startEngine() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            guard let audioFile = try? AVAudioFile(forReading: url) else { return }
            self.filePlayerNode.stop()
            self.filePlayerNode.scheduleFile(audioFile, at: nil) {
                DispatchQueue.main.async { self.isPlayingImportedFile = false }
            }
            self.filePlayerNode.play()
            self.isPlayingImportedFile = true
        }
    }
    
    func stopImportedAudio() {
        filePlayerNode.stop()
        isPlayingImportedFile = false
    }
    
    func toggleVoiceRecording() {
        if isRecordingVoice {
            isRecordingVoice = false
            recordedFile = nil
        } else {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("vocaller_2026_\(Int(Date().timeIntervalSince1970)).m4a")
            let tapFormat = reverbNode.outputFormat(forBus: 0)
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: tapFormat.sampleRate > 0 ? tapFormat.sampleRate : 48000.0,
                AVNumberOfChannelsKey: 2,
                AVEncoderBitRateKey: 128000
            ]
            recordedFile = try? AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
            lastRecordedAudioURL = url
            isRecordingVoice = true
            if !isRunning { startEngine() }
        }
    }
}
