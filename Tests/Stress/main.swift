// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import Foundation
func pt(_ x:F,_ y:F)->CGPoint {CGPoint(x:x,y:y)}
var seed:UInt64=27491837
func rnd(_ upper:Int) -> Int {
    seed=seed &* 6364136223846793005 &+ 1442695040888963407
    return Int((seed>>32)%UInt64(upper))
}
let screens=[CGRect(x:0,y:0,width:1728,height:1117),CGRect(x:1728,y:217,width:1600,height:900)]
var frames=0, meals=0, tossed=0, rolls=0, stuck=0, long=0, failedMeals=0, still=0, wrong=0, disappear=0
var worst:F=0, longest:F=0
let samples=420
for run in 0..<samples {
    let size:F=[0.58,0.84,1.18][(run/3)%3]
    var m=Motion()
    m.mode=FollowMode.allCases[run%3];m.life=IdleLife(seed:seed)
    var p=pt(900,620),dest=p
    m.configureDisplays(screens,mouse:p,size:size)
    var hold=0, key=0, remain=0
    var duration:F=0, out=0
    let hz:F=[30.0,60,75,120,144][(run/9)%5]
    for i in 0..<(Int(hz*8)+960) {
        let chase=i>=Int(hz*8)
        var wheel:F=0
        let step:F=chase ? 1/60 : (rnd(100)==0 ? 0.16:(1/hz)*(F(90+rnd(21))/100))
        if chase {key=0} else {
            if remain==0 {
                let r=screens[rnd(2)]
                dest=pt(r.minX+F(rnd(Int(r.width))),max(225,r.minY+F(rnd(Int(r.height)))))
                remain=1+rnd(Int(hz*0.45))
            }
            let f:F=1/F(remain)
            p=pt(mix(p.x,dest.x,f),mix(p.y,dest.y,f));remain-=1
            if hold>0 {hold-=1} else {
                key=0
                if rnd(100)<4 {key=[1,2,4,4,1,4][rnd(6)];hold=rnd(key==4 ? 5:Int(hz*0.65))}
            }
            if rnd(100)<3 {wheel=rnd(2)==0 ? 4:-4}
        }
        let bounds=screens.first{$0.contains(p)}!
        let fed=m.feeding, thrown=m.release.active && m.release.thrown, rolled=m.release.rollingOnFloor
        m.pointer(to:p,dt:step,size:size,bounds:bounds,buttons:key,wheel:wheel)
        precondition([m.pos.x,m.pos.y,m.presented.x,m.presented.y,m.vx,m.vy,m.yaw,m.clock,m.runBlend,m.opacity,m.sleep].allSatisfy{$0.isFinite})
        if !fed && m.feeding {duration=0;meals+=1}
        if m.feeding {duration+=min(step,0.08)}
        if fed && !m.feeding {
            if duration<2.85 {failedMeals+=1;if failedMeals<=5 {print("early",run,i,duration)}}
            longest=max(longest,duration)
        }
        if m.feeding && duration>4.5 {long+=1}
        if !thrown && m.release.active && m.release.thrown {tossed+=1}
        if !rolled && m.release.rollingOnFloor {rolls+=1}
        out=screens.contains{$0.insetBy(dx:-60,dy:-60).contains(m.presented)} ? 0:out+1
        if out==4 {disappear+=1}
        frames+=1
        if chase && !m.feeding && !m.release.active && !m.carry.active && m.buttons==0 && m.grip==0 && m.idle>1.6 {
            let d=hypot(m.pos.x-p.x,m.pos.y-p.y)
            if d<80*size {break}
        }
    }
    let d=hypot(m.pos.x-p.x,m.pos.y-p.y)
    worst=max(worst,d/size)
    if m.feeding || m.release.active || m.carry.active || m.buttons != 0 || m.grip != 0 {stuck+=1; if stuck<=3 {print("stuck",run,p,m.pos,m.feeding,m.release.active,m.carry.active)}}
    if d>80*size {wrong+=1;if wrong<=4 {print("wrong",run,p,m.pos)}}
}
print("runs",samples,"frames",frames,"meals",meals,"early",failedMeals,"long",long,"longest",longest,"tosses",tossed,"rolls",rolls,"stuck",stuck,"outside",disappear,"wrong",wrong,"max d zoom-adjusted",worst)

precondition(stuck==0 && wrong==0 && disappear==0 && failedMeals==0 && long==0)
