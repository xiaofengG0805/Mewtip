// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AVFoundation
import QuartzCore

enum CatCue:String, CaseIterable {
    case meow, pat, land, roll, snack, purr
    var minimumGap:Double {
        switch self {
        case .pat:return 0.095
        case .land:return 0.18
        case .roll:return 0.6
        case .meow:return 0.78
        case .snack:return 1
        case .purr:return 2.4
        }
    }
}

// Sample the same animation clocks before and after a frame. A fixed threshold
// crossing survives missed frames and never queues an action after it was cancelled.
struct SoundFrame {
    let left,right,pickup,land,turn,bite,sleep:F
    init(_ m:Motion) {
        left=m.left.age;right=m.right.age
        pickup=m.carry.active ? m.carry.pickupAge : -1
        let r=m.release
        let free=r.active && !r.returning && !r.cancelled
        land=free && !r.rollingOnFloor ? r.age-(r.thrown ? r.flightTime-0.035:0.117) : -1
        turn=free && r.rollingOnFloor ? r.age-(r.wheel?.lead ?? 0) : -1
        bite=m.life.action == .snack && m.life.eating ? m.life.time-m.life.start : -1
        sleep=m.life.sleepingTime
    }
    func cue(after old:SoundFrame)->CatCue? {
        if pickup>=0.022 && old.pickup<0.022 {return .meow}
        if land>=0 && old.land<0 {return .land}
        if turn>=0 && old.turn<0 {return .roll}
        if bite>=0.68 && old.bite<0.68 {return .snack}
        if sleep>0 && old.sleep==0 {return .purr}
        if pickup<0 && ((left>=0.103 && old.left<0.103) || (right>=0.103 && old.right<0.103)) {return .pat}
        return nil
    }
}

// Audio decoding and device startup must not block the display-link callback.
// Access to the native players is confined to this serial queue.
private final class SoundOutput {
    private let queue=DispatchQueue(label:"local.pointercat.sounds",qos:.userInitiated)
    private var players=[CatCue:AVAudioPlayer]()
    private var current:CatCue?
    private var last=[CatCue:Double]()
    private var patIndex=0
    private var level:Float=0
    private let silentCheck:Bool
    init(check:Bool){silentCheck=check}
    func configure(enabled:Bool,volume:Double) {
        queue.async { [self] in
            level=silentCheck ? 0:Float(volume)
            if !enabled || volume<=0 {
                stopNow()
                players.removeAll();last.removeAll()
                return
            }
            if players.isEmpty {
                for cue in CatCue.allCases {
                    guard let url=Bundle.main.url(forResource:cue.rawValue,withExtension:"wav",subdirectory:"Sounds"),
                          let p=try? AVAudioPlayer(contentsOf:url) else {continue}
                    p.volume=level
                    players[cue]=p
                }
            }
            if let current {players[current]?.setVolume(level,fadeDuration:0.02)}
        }
    }
    private func stopNow() {
        if let current {players[current]?.stop()}
        current=nil
    }
    func stop(_ only:CatCue?=nil) {
        queue.async { [self] in
            if only==nil || current==only {stopNow()}
        }
    }
    func play(_ cue:CatCue,preview:Bool=false) {
        queue.async { [self] in
            let now=CACurrentMediaTime()
            guard let p=players[cue],preview || now-(last[cue] ?? -100)>cue.minimumGap else {return}
            stopNow()
            var amplitude:Float=1
            if cue == .pat {
                amplitude=[Float(1),0.92,0.87,0.97][patIndex%4]
                patIndex+=1
            }
            p.volume=level*amplitude
            p.currentTime=0
            if p.play() {current=cue;last[cue]=now}
        }
    }
    func validate() {
        precondition(silentCheck)
        queue.sync {
            precondition(players.count==CatCue.allCases.count)
            for (cue,p) in players {
                precondition(p.duration>0.1 && p.volume==0 && p.prepareToPlay())
                print("Loaded",cue.rawValue,p.duration)
            }
        }
        for cue in CatCue.allCases {
            play(cue,preview:true)
            queue.sync {precondition(current==cue && players[cue]?.volume==0)}
        }
        stop()
        queue.sync {precondition(current==nil && !players.values.contains(where:{$0.isPlaying}))}
        print("Six native players started silently, stopped, no overlapping sounds")
    }
}

final class CatSounds {
    private let prefs:UserDefaults
    private let output:SoundOutput
    private(set) var enabled:Bool
    private(set) var volume:Double
    var audible:Bool {enabled && volume>0}
    init(_ prefs:UserDefaults,check:Bool) {
        self.prefs=prefs
        enabled=prefs.bool(forKey:"interactionSounds")
        let saved=prefs.object(forKey:"interactionVolume") as? Double ?? 0.6
        volume=saved.isFinite ? min(1,max(0,saved)):0.6
        output=SoundOutput(check:check)
        if enabled {output.configure(enabled:true,volume:volume)}
    }
    func setEnabled(_ on:Bool){
        enabled=on;prefs.set(on,forKey:"interactionSounds")
        output.configure(enabled:on,volume:volume)
    }
    func setVolume(_ value:Double){
        volume=min(1,max(0,value));prefs.set(volume,forKey:"interactionVolume")
        output.configure(enabled:enabled,volume:volume)
    }
    func preview(){if audible {output.play(.meow,preview:true)}}
    func stop(){output.stop()}
    func advance(from before:SoundFrame,to motion:Motion){
        guard audible else {return}
        let frame=SoundFrame(motion)
        if before.sleep>0 && frame.sleep==0 {output.stop(.purr)}
        if before.bite>=0 && frame.bite<0 {output.stop(.snack)}
        if let cue=frame.cue(after:before) {output.play(cue)}
    }
    func validatePlayers(){output.validate()}
}
