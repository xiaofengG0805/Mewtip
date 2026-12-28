// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import Foundation
let area=CGRect(x:0,y:0,width:2048,height:1180)
let p=CGPoint(x:600,y:500)
var cases=0
for hz in [60,120] {
    let dt=1/F(hz)
    for flags in 0...7 {
        let tap=flags&1 != 0,lift=flags&2 != 0,wheel=flags&4 != 0
        for button in [1,2] {
            func step(_ m:inout Motion,_ x:F=0,_ pressed:Int=0,_ pulse:F=0) {
                m.pointer(to:CGPoint(x:p.x+x,y:p.y),dt:dt,size:0.84,bounds:area,buttons:pressed,
                          wheel:wheel ? pulse:0,tapEnabled:tap,liftEnabled:lift)
            }
            var base=Motion()
            for _ in 0..<hz {step(&base)}
            var m=base
            step(&m,0,button);step(&m)
            precondition((m.sinceTap<0.1)==tap)
            m=base
            for i in -hz...0 {
                let t=F(i)*dt,x=40*ease((t+0.93)/0.3)+1760*max(0,t+0.11)
                step(&m,x,i<0 ? button:0)
            }
            precondition(m.release.thrown==lift && m.sinceTap>1)
            m=base;step(&m,0,0,1)
            precondition(m.release.rollingOnFloor==wheel)
            m=base;step(&m,0,4)
            precondition(m.feeding)
            for _ in 1...hz*2 {step(&m,440,button,1);precondition(m.feeding)}
            for _ in 1...hz*6 {step(&m,440)}
            precondition(!m.feeding && !m.release.active && abs(m.pos.x-p.x-440-46*0.84)<1)
            cases+=1
        }
    }
}
print("Tap, drag, toss, wheel, independent protected meal and return passed",cases,"combinations")
for state in [15,30] {
    var ready:Motion?
    for seed in 1...64 {
        var m=Motion()
        m.life=IdleLife(seed:UInt64(seed))
        for _ in 0..<(state==15 ? 635:112) {m.pointer(to:p,dt:1/60,size:0.84,bounds:area,buttons:0)}
        if m.quietRate==state {ready=m;break}
    }
    let m=ready!
    precondition(m.canWait(dt:1/120,mouse:p,buttons:0,wheel:0))
    for key in [1,2,4] {precondition(!m.canWait(dt:1/120,mouse:p,buttons:key,wheel:0))}
    precondition(!m.canWait(dt:1/120,mouse:p,buttons:0,wheel:1))
    precondition(!m.canWait(dt:1/120,mouse:CGPoint(x:734,y:450),buttons:0,wheel:0))
    print(state,"Hz pose accepts new button, wheel and pointer on first sample")
}
