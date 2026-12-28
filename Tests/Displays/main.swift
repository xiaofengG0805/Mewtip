// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit
func point(_ x:F,_ y:F)->CGPoint {CGPoint(x:x,y:y)}
func middle(_ r:CGRect)->CGPoint {point(r.midX,r.midY)}
let a=CGRect(x:0,y:0,width:1728,height:1117)
let b=CGRect(x:1728,y:217,width:1600,height:900)
let c=CGRect(x:3328,y:-160,width:1920,height:1080)
let d=CGRect(x:-1100,y:-130,width:1100,height:800)
let e=CGRect(x:240,y:1117,width:1450,height:1000)
let f=CGRect(x:2100,y:1117,width:1350,height:830)
let g=CGRect(x:-1090,y:-930,width:1400,height:800)
let layouts=[[a,b],[a,d],[a,e],[a,b,c],[a,b,f],[d,a,b],[a,d,g]]
var total=0,meal=0
for frames in layouts {
    for reverse in [true,false] {
        let src=reverse ? frames.last!:frames[0]
        let dst=reverse ? frames[0]:frames.last!
        let from=middle(src),to=middle(dst)
        for zoom:F in [0.58,0.84,1.18] {
            for mode in FollowMode.allCases {
                for action in 0...2 {
                    var m=Motion()
                    m.configureDisplays(frames,mouse:from,size:zoom)
                    m.mode=mode
                    for _ in 1...60 {m.pointer(to:from,dt:1/60,size:zoom,bounds:src,buttons:0)}
                    if action==1 {m.pointer(to:from,dt:1/60,size:zoom,bounds:src,buttons:4)}
                    if action==2 {m.pointer(to:from,dt:1/60,size:zoom,bounds:src,buttons:0,wheel:1)}
                    var seen=false,arrived=false
                    for i in 0..<3600 {
                        let old=m.presented
                        let dt:F=i<50 ? 1/60:(i<280 ? 1/120:1/75)
                        m.pointer(to:to,dt:dt,size:zoom,bounds:dst,buttons:0)
                        if action==1 && m.feeding {precondition(m.presented==old)}
                        if i==0 && action==0 {precondition(!dst.contains(m.presented),"teleport")}
                        if frames.count>2 && frames[1].contains(m.presented) {seen=true}
                        precondition(frames.contains{$0.contains(m.presented)},"escaped \(frames) \(m.presented)")
                        if action != 0 && m.release.returning {
                            precondition(hypot(m.presented.x-old.x,m.presented.y-old.y)<=585*m.playbackStep*zoom,"jump \(old) to \(m.presented)")
                        }
                        if !m.release.active && !m.feeding && hypot(m.pos.x-to.x-46*zoom,m.pos.y-to.y+37*zoom)<1 {
                            arrived=true;break
                        }
                    }
                    precondition(arrived && (frames.count==2 || seen),"stuck \(src) to \(dst) at \(m.presented) \(mode) \(zoom) \(action) \(seen)")
                    if action==1 {meal+=1}
                    total+=1
                }
            }
        }
    }
}
print("Mixed layouts, scale, modes, 60/120/75 Hz",total,"including",meal,"meal chases")
var unplug=0
for remaining in [[a],[d,a],[e,a]] {
    for action in 0...4 {
        let from=middle(b),to=middle(remaining[0])
        var m=Motion()
        m.configureDisplays([a,b],mouse:from,size:0.84)
        for i in 0...100 {
            let x=from.x+(action==3 || action==4 ? min(240,F(i)*2.7):0)
            m.pointer(to:point(x,from.y),dt:1/120,size:0.84,bounds:b,buttons:action>=3 ? 1:0)
        }
        if action != 3 {m.pointer(to:from,dt:1/120,size:0.84,bounds:b,buttons:action==1 ? 4:0,wheel:action==2 ? 1:0)}
        if action==3 {precondition(m.carry.active)}
        if action==4 {precondition(m.release.active)}
        m.configureDisplays(remaining,mouse:to,size:0.84)
        precondition(remaining[0].contains(m.presented) && !m.carry.active && !m.release.active)
        precondition(m.feeding==(action==1))
        for _ in 0...610 {m.pointer(to:to,dt:1/120,size:0.84,bounds:remaining[0],buttons:0)}
        precondition(remaining[0].contains(m.presented) && !m.feeding && m.tap==0)
        let win=CGRect(x:b.midX,y:b.midY,width:548,height:458)
        let fixed=fittedPanel(win,areas:remaining,mouse:to)
        precondition(remaining.contains{$0.contains(fixed)})
        precondition(fittedPanel(fixed,areas:remaining,mouse:to)==fixed)
        unplug+=1
    }
}
print("Disconnect, rebase, keep meal, reset stale pickup and panel recovery",unplug)
