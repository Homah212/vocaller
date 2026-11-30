import SwiftUI
import CoreAudio
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var engine = VocoderAudioEngine()
    @StateObject private var store = SubscriptionAndAdManager()
    @State private var selectedMenu: VocoderSubMenu = .characters
    @State private var showAudioImporter = false
    
    @State private var adminPasswordInput: String = ""
    @State private var adminFeedbackMessage: String = ""
    
    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.03, blue: 0.03)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                HStack {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(engine.isRunning ? Color.white : Color.white.opacity(0.25))
                            .frame(width: 10, height: 10)
                            .shadow(color: engine.isRunning ? .white : .clear, radius: 6)
                        
                        Text("VOCALLER")
                            .font(.system(size: 20, weight: .black, design: .monospaced))
                            .tracking(4)
                            .foregroundColor(.white)
                        
                        Text("2026")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.white)
                            .foregroundColor(.black)
                            .cornerRadius(4)
                    }
                    
                    Spacer()
                    
                    Button(action: { selectedMenu = .proAdmin }) {
                        HStack(spacing: 6) {
                            Image(systemName: store.isAdminUnlocked ? "shield.checkered" : (store.isProSubscribed ? "checkmark.seal.fill" : "crown.fill"))
                            Text(store.isAdminUnlocked ? "ADMIN K2000" : (store.isProSubscribed ? "PRO ACTIF" : "PRO 1,00 €/MOIS"))
                        }
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(store.hasUnlimitedAccess ? Color.white : Color.white.opacity(0.12))
                        .foregroundColor(store.hasUnlimitedAccess ? .black : .white)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.4), lineWidth: 1))
                        .cornerRadius(20)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
                
                K2000StudioMeterBar(audioLevel: engine.audioLevel, dbLevel: engine.dbLevel, isRunning: engine.isRunning)
                    .padding(.horizontal, 20)
                
                HStack(spacing: 8) {
                    ForEach(VocoderSubMenu.allCases) { menu in
                        Button(action: {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                selectedMenu = menu
                            }
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: menu.icon)
                                    .font(.system(size: 12, weight: .bold))
                                Text(menu.rawValue)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(selectedMenu == menu ? Color.white : Color.white.opacity(0.06))
                            .foregroundColor(selectedMenu == menu ? .black : .white.opacity(0.75))
                            .cornerRadius(10)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        switch selectedMenu {
                        case .characters:
                            charactersSubMenu
                        case .dsp:
                            dspStudioSubMenu
                        case .routing:
                            audioRoutingSubMenu
                        case .proAdmin:
                            proAndAdminSubMenu
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                }
                
                Button(action: {
                    if engine.isRunning {
                        engine.stopEngine()
                    } else {
                        store.requireAdBeforeAction {
                            engine.startEngine()
                        }
                    }
                }) {
                    HStack(spacing: 12) {
                        Image(systemName: engine.isRunning ? "stop.fill" : "mic.fill")
                            .font(.system(size: 16, weight: .bold))
                        Text(engine.isRunning ? "COUPER LE VOCODEUR" : (store.hasUnlimitedAccess ? "ACTIVER EN DIRECT" : "ACTIVER (PUB VIDÉO)"))
                            .font(.system(size: 14, weight: .black, design: .monospaced))
                            .tracking(2)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(engine.isRunning ? Color.white.opacity(0.15) : Color.white)
                    .foregroundColor(engine.isRunning ? .white : .black)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white, lineWidth: 1.5))
                    .cornerRadius(14)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            
            if store.isShowingRewardedVideoAd {
                ZStack {
                    Color.black.opacity(0.95).ignoresSafeArea()
                    VStack(spacing: 20) {
                        Image(systemName: "play.rectangle.fill")
                            .font(.system(size: 56))
                            .foregroundColor(.white)
                        Text("PUBLICITÉ VIDÉO EN COURS")
                            .font(.system(size: 16, weight: .black, design: .monospaced))
                            .tracking(2)
                            .foregroundColor(.white)
                        Text("Démarrage automatique dans \(store.adCountdown)s...")
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundColor(.white.opacity(0.7))
                        
                        Button(action: {
                            store.isShowingRewardedVideoAd = false
                            selectedMenu = .proAdmin
                        }) {
                            Text("SUPPRIMER LES PUBS — 1,00 € / MOIS")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 10)
                                .background(Color.white)
                                .foregroundColor(.black)
                                .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(30)
                    .background(Color.white.opacity(0.08))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.3), lineWidth: 1))
                    .cornerRadius(20)
                }
            }
        }
        .frame(minWidth: 700, minHeight: 580)
        .fileImporter(isPresented: $showAudioImporter, allowedContentTypes: [.audio]) { result in
            if case .success(let url) = result {
                _ = url.startAccessingSecurityScopedResource()
                engine.importedAudioURL = url
            }
        }
    }
    
    private var charactersSubMenu: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 4), spacing: 14) {
            ForEach(VocoderPreset.allPresets) { preset in
                let isLocked = preset.isPro && !store.hasUnlimitedAccess && !store.unlockedTemporaryPresets.contains(preset.name)
                let isSelected = engine.currentPreset.name == preset.name
                
                Button(action: {
                    if isLocked {
                        store.unlockPresetWithAd(presetName: preset.name) {
                            engine.applyPreset(preset)
                        }
                    } else {
                        engine.applyPreset(preset)
                    }
                }) {
                    ZStack(alignment: .topTrailing) {
                        VStack {
                            Image(systemName: preset.characterSymbol)
                                .font(.system(size: 34, weight: .light))
                                .foregroundColor(isSelected ? .black : .white)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 92)
                        .background(isSelected ? Color.white : Color.white.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(isSelected ? Color.white : Color.white.opacity(0.18), lineWidth: isSelected ? 2 : 1)
                        )
                        .cornerRadius(16)
                        
                        if isLocked {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 10, weight: .bold))
                                .padding(6)
                                .background(Color.black)
                                .foregroundColor(.white)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.white.opacity(0.4), lineWidth: 1))
                                .padding(6)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
    private var dspStudioSubMenu: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                ForEach(CarrierWaveform.allCases) { wave in
                    Button(action: { engine.waveform = wave }) {
                        Text(wave.rawValue)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(engine.waveform == wave ? Color.white : Color.white.opacity(0.08))
                            .foregroundColor(engine.waveform == wave ? .black : .white)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }
            }
            
            Toggle(isOn: $engine.noiseReductionEnabled) {
                Text("RÉDUCTION DE BRUIT INTELLIGENTE (ANTI-SOUFFLE)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
            }
            .toggleStyle(.switch)
            .tint(.white)
            .padding(14)
            .background(Color.white.opacity(0.06))
            .cornerRadius(12)
            
            VStack(spacing: 14) {
                FuturisticSliderRow(title: "SEUIL RÉDUCTION BRUIT", value: $engine.noiseGateThreshold, range: 0.001...0.04, unit: "")
                Divider().background(Color.white.opacity(0.15))
                FuturisticSliderRow(title: "HAUTEUR (PITCH)", value: $engine.pitchShift, range: -1200...1200, unit: "ct")
                FuturisticSliderRow(title: "TIMBRE (FORMANT)", value: $engine.formantShift, range: 0.5...1.8, unit: "x")
                FuturisticSliderRow(title: "PORTEUSE (CARRIER)", value: $engine.carrierFrequency, range: 40...600, unit: "Hz")
                FuturisticSliderRow(title: "MIX VOCODEUR", value: $engine.dryWetMix, range: 0...1.0, unit: "")
                FuturisticSliderRow(title: "FILTRE COUPURE", value: $engine.filterCutoff, range: 300...13500, unit: "Hz")
                FuturisticSliderRow(title: "RÉSONANCE", value: $engine.resonance, range: 0...20, unit: "dB")
                FuturisticSliderRow(title: "SATURATION", value: $engine.distortionAmount, range: 0...80, unit: "%")
                FuturisticSliderRow(title: "ESPACE REVERB", value: $engine.reverbMix, range: 0...90, unit: "%")
            }
            .padding(16)
            .background(Color.white.opacity(0.05))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.15), lineWidth: 1))
            .cornerRadius(16)
        }
    }
    
    private var audioRoutingSubMenu: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("PÉRIPHÉRIQUES ENTRÉE / SORTIE")
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .tracking(1.5)
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: { engine.refreshAudioDevices() }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .buttonStyle(.plain)
                }
                
                HStack {
                    Text("ENTRÉE (MICRO)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.7))
                    Spacer()
                    Picker("", selection: $engine.selectedInputID) {
                        ForEach(engine.inputDevices) { device in
                            Text(device.name).tag(device.id)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: 260)
                    .onChange(of: engine.selectedInputID) { _, _ in
                        engine.restartIfRunning()
                    }
                }
                
                Divider().background(Color.white.opacity(0.15))
                
                HStack {
                    Text("SORTIE (OBS / BLACKHOLE)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.7))
                    Spacer()
                    Picker("", selection: $engine.selectedOutputID) {
                        ForEach(engine.outputDevices) { device in
                            Text(device.name).tag(device.id)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: 260)
                    .onChange(of: engine.selectedOutputID) { _, _ in
                        engine.restartIfRunning()
                    }
                }
            }
            .padding(16)
            .background(Color.white.opacity(0.06))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.15), lineWidth: 1))
            .cornerRadius(14)
            
            Toggle(isOn: $engine.muteOutput) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("COUPER MON RETOUR (ANTI-ÉCHO)")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    Text("Coupe le retour dans ton casque tout en diffusant ou enregistrant")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .toggleStyle(.switch)
            .tint(.white)
            .padding(16)
            .background(Color.white.opacity(0.06))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.15), lineWidth: 1))
            .cornerRadius(14)
            
            HStack(spacing: 12) {
                Button(action: { showAudioImporter = true }) {
                    HStack {
                        Image(systemName: "waveform.badge.plus")
                        Text(engine.importedAudioURL?.lastPathComponent ?? "IMPORTER PISTE AUDIO")
                            .lineLimit(1)
                    }
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.white.opacity(0.1))
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .buttonStyle(.plain)
                
                if engine.importedAudioURL != nil {
                    Button(action: { engine.togglePlayImportedFile() }) {
                        Image(systemName: engine.isPlayingImportedFile ? "stop.fill" : "play.fill")
                            .padding(12)
                            .background(Color.white)
                            .foregroundColor(.black)
                            .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .background(Color.white.opacity(0.05))
            .cornerRadius(14)
            
            HStack(spacing: 12) {
                Button(action: { engine.toggleVoiceRecording() }) {
                    HStack {
                        Circle()
                            .fill(engine.isRecordingVoice ? Color.black : Color.white)
                            .frame(width: 8, height: 8)
                        Text(engine.isRecordingVoice ? "ARRÊTER L'ENREGISTREMENT" : "ENREGISTRER LA VOIX")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(engine.isRecordingVoice ? Color.white : Color.white.opacity(0.1))
                    .foregroundColor(engine.isRecordingVoice ? .black : .white)
                    .cornerRadius(10)
                }
                .buttonStyle(.plain)
                
                if !engine.isRecordingVoice, let url = engine.lastRecordedAudioURL {
                    ShareLink(item: url) {
                        Image(systemName: "square.and.arrow.up")
                            .padding(12)
                            .background(Color.white)
                            .foregroundColor(.black)
                            .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .background(Color.white.opacity(0.05))
            .cornerRadius(14)
        }
    }
    private var proAndAdminSubMenu: some View {
        VStack(spacing: 18) {
            VStack(spacing: 12) {
                HStack {
                    Text("VOCALLER PRO")
                        .font(.system(size: 16, weight: .black, design: .monospaced))
                        .tracking(2)
                        .foregroundColor(.white)
                    Spacer()
                    Text("1,00 € / MOIS")
                        .font(.system(size: 14, weight: .black, design: .monospaced))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.white)
                        .foregroundColor(.black)
                        .cornerRadius(6)
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    Label("Zéro publicité vidéo avant les appels", systemImage: "checkmark")
                    Label("Accès illimité aux 12 personnages vocaux", systemImage: "checkmark")
                    Label("Console DSP Studio complète & réduction de bruit HD", systemImage: "checkmark")
                }
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.8))
                .frame(maxWidth: .infinity, alignment: .leading)
                
                Button(action: {
                    Task { await store.purchaseMonthlyPro() }
                }) {
                    Text(store.isProSubscribed ? "ABONNEMENT ACTIF" : "S'ABONNER POUR 1,00 € / MOIS")
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .foregroundColor(.black)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
                
                Button(action: {
                    Task { await store.restorePurchases() }
                }) {
                    Text("Restaurer mes achats")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.5))
                }
                .buttonStyle(.plain)
            }
            .padding(18)
            .background(Color.white.opacity(0.07))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.3), lineWidth: 1))
            .cornerRadius(16)
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "key.fill")
                        .foregroundColor(.white)
                    Text("ACCÈS ADMIN ILLIMITÉ")
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                        .tracking(2)
                        .foregroundColor(.white)
                }
                
                if store.isAdminUnlocked {
                    HStack {
                        Text("MODE ADMIN ACTIF — ACCÈS ILLIMITÉ")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                        Spacer()
                        Button("Verrouiller") {
                            store.logoutAdmin()
                            adminFeedbackMessage = ""
                        }
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.2))
                        .foregroundColor(.white)
                        .cornerRadius(6)
                        .buttonStyle(.plain)
                    }
                } else {
                    HStack(spacing: 10) {
                        SecureField("Mot de passe Admin", text: $adminPasswordInput)
                            .textFieldStyle(.plain)
                            .padding(10)
                            .background(Color.black)
                            .foregroundColor(.white)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.3), lineWidth: 1))
                            .cornerRadius(8)
                        
                        Button("DÉBLOQUER") {
                            if store.verifyAdminPassword(adminPasswordInput) {
                                adminFeedbackMessage = "Accès Admin illimité activé."
                                adminPasswordInput = ""
                            } else {
                                adminFeedbackMessage = "Mot de passe incorrect."
                            }
                        }
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.white)
                        .foregroundColor(.black)
                        .cornerRadius(8)
                        .buttonStyle(.plain)
                    }
                    
                    if !adminFeedbackMessage.isEmpty {
                        Text(adminFeedbackMessage)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.white.opacity(0.75))
                    }
                }
            }
            .padding(16)
            .background(Color.white.opacity(0.04))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.15), lineWidth: 1))
            .cornerRadius(16)
        }
    }
}

struct K2000StudioMeterBar: View {
    let audioLevel: Float
    let dbLevel: Float
    let isRunning: Bool
    private let segmentCount = 30
    
    private func segmentColor(for index: Int) -> Color {
        let ratio = Double(index) / Double(segmentCount - 1)
        if ratio < 0.15 {
            return Color(red: 0.78, green: 0.80, blue: 0.84)
        } else if ratio < 0.70 {
            return Color(red: 0.12, green: 0.85, blue: 0.35)
        } else if ratio < 0.88 {
            return Color(red: 0.95, green: 0.65, blue: 0.10)
        } else {
            return Color(red: 0.95, green: 0.15, blue: 0.15)
        }
    }
    
    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let sweep = (sin(time * (isRunning ? 4.4 : 1.8)) + 1.0) / 2.0
            let k2000Head = sweep * Double(segmentCount - 1)
            let voiceFill = Double(audioLevel) * Double(segmentCount - 1)
            
            VStack(spacing: 4) {
                HStack(spacing: 3) {
                    ForEach(0..<segmentCount, id: \.self) { index in
                        let idx = Double(index)
                        let distK2000 = abs(idx - k2000Head)
                        let k2000Glow = exp(-(distK2000 * distK2000) / (2.0 * (isRunning ? 2.4 : 1.8)))
                        let isVoiceLit = isRunning && idx <= voiceFill && audioLevel > 0.03
                        let baseColor = segmentColor(for: index)
                        
                        RoundedRectangle(cornerRadius: 2)
                            .fill(
                                isVoiceLit
                                ? baseColor
                                : baseColor.opacity(isRunning ? max(0.10, k2000Glow * 0.85) : max(0.08, k2000Glow * 0.35))
                            )
                            .frame(height: isVoiceLit ? 22 : (k2000Glow > 0.5 && isRunning ? 18 : 14))
                            .shadow(
                                color: (isVoiceLit || (k2000Glow > 0.65 && isRunning)) ? baseColor.opacity(0.8) : .clear,
                                radius: 5
                            )
                    }
                }
                .frame(height: 26)
                
                HStack {
                    Text("-60")
                    Spacer()
                    Text("-42")
                    Spacer()
                    Text("-24")
                    Spacer()
                    Text("-12")
                    Spacer()
                    Text("-6")
                    Spacer()
                    Text(String(format: "%.1f dB", dbLevel))
                        .foregroundColor(dbLevel > -6.0 ? .red : .white.opacity(0.8))
                }
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundColor(.white.opacity(0.45))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.04))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.18), lineWidth: 1))
            .cornerRadius(10)
        }
    }
}

struct FuturisticSliderRow: View {
    let title: String
    @Binding var value: Float
    let range: ClosedRange<Float>
    let unit: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.75))
                Spacer()
                Text(String(format: unit == "" ? "%.2f" : "%.0f %@", value, unit))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
            }
            Slider(value: $value, in: range)
                .tint(.white)
        }
    }
}

