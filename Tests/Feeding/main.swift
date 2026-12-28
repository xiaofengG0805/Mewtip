// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import Foundation
let a=CGRect(x:0,y:0,width:1728,height:1117), b=CGRect(x:1728,y:217,width:1600,height:900)
for hz:F in [60,120] {
    for mode in FollowMode.allCases {
        for rev in [false,true] {
            var shifted=0, noReturn=0, maxShift:F=0;var failures=[Int](), late=0, success=0, lost=0
            for lead in 0...60 {
                var m=Motion();m.mode=mode
                m.life=IdleLife(seed:21)
                let first=rev ? b:a, next=rev ? a:b
                func position(_ n:Int) -> CGPoint {CGPoint(x:1728+(rev ? -1:1)*(1+1200*F(n)/hz),y:620)}
                m.configureDisplays([a,b],mouse:position(-Int(hz/2)),size:0.84)
                for i in (-Int(hz/2))..<lead {
                    m.pointer(to:position(i),dt:1/hz,size:0.84,bounds:i<0 ? first:next,buttons:0)
                }
                let previous=m.pos
                m.pointer(to:position(lead),dt:1/hz,size:0.84,bounds:next,buttons:4)
                if !m.feeding {failures.append(lead);if first.contains(previous){lost+=1};continue}
                var n=0
                while m.feeding && n<Int(hz*6) {
                    m.pointer(to:CGPoint(x:next.midX,y:next.midY),dt:1/hz,size:0.84,bounds:next,buttons:0)
                    n+=1
                }
                let drift=hypot(m.pos.x-previous.x,m.pos.y-previous.y)
                if drift>0.01 {shifted+=1;maxShift=max(maxShift,drift)}
                for _ in 0..<Int(hz*9) {
                    m.pointer(to:CGPoint(x:next.midX,y:next.midY),dt:1/hz,size:0.84,bounds:next,buttons:0)
                    if !m.release.active {break}
                }
                if m.release.active || hypot(m.pos.x-next.midX-46*0.84,m.pos.y-next.midY+37*0.84)>1 {noReturn+=1}
                if n<Int(hz*2.8) || n>Int(hz*4) {late+=1} else {success+=1}
            }
            print(hz,mode,"reverse",rev,"ok",success,"lost",failures,"old",lost,"other failure",late,"shift",shifted,maxShift,"failed return",noReturn)
            precondition(success==61 && shifted==0 && noReturn==0)
        }
    }
}
