// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit
import ImageIO
import UniformTypeIdentifiers

func bitmap(_ width:Int,_ height:Int) -> CGContext {
    CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,
              space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
}
func save(_ c:CGContext,_ path:String) {
    let dest=CGImageDestinationCreateWithURL(URL(fileURLWithPath:path) as CFURL,UTType.png.identifier as CFString,1,nil)!
    CGImageDestinationAddImage(dest,c.makeImage()!,nil);precondition(CGImageDestinationFinalize(dest))
}
func still(_ m:Motion)->Motion {
    var pose=m
    pose.tail.advance(yaw:m.yaw,spin:0,phase:m.beat,clock:m.clock,walk:m.moving,
                      run:m.runBlend,rest:m.sleep,pace:m.speed,dt:1/120)
    return pose
}
// Approved round paw (A). Render the silhouette directly for each icon size.
private func drawPawIcon(_ c:CGContext,_ pixels:Int) {
    let small=pixels<=32, scale=F(pixels)/1000
    c.translateBy(x:F(pixels)/2,y:F(pixels)/2)
    c.scaleBy(x:scale,y:-scale)
    var p=CGMutablePath()
    p.move(to:pt(-132,-410))
    p.addLine(to:pt(132,-410))
    p.addCurve(to:pt(320,-384),control1:pt(224,-410),control2:pt(270,-410))
    p.addCurve(to:pt(384,-320),control1:pt(349,-368),control2:pt(368,-349))
    p.addCurve(to:pt(410,-132),control1:pt(410,-270),control2:pt(410,-224))
    p.addLine(to:pt(410,132))
    p.addCurve(to:pt(384,320),control1:pt(410,224),control2:pt(410,270))
    p.addCurve(to:pt(320,384),control1:pt(368,349),control2:pt(349,368))
    p.addCurve(to:pt(132,410),control1:pt(270,410),control2:pt(224,410))
    p.addLine(to:pt(-132,410))
    p.addCurve(to:pt(-320,384),control1:pt(-224,410),control2:pt(-270,410))
    p.addCurve(to:pt(-384,320),control1:pt(-349,368),control2:pt(-368,349))
    p.addCurve(to:pt(-410,132),control1:pt(-410,270),control2:pt(-410,224))
    p.addLine(to:pt(-410,-132))
    p.addCurve(to:pt(-384,-320),control1:pt(-410,-224),control2:pt(-410,-270))
    p.addCurve(to:pt(-320,-384),control1:pt(-368,-349),control2:pt(-349,-368))
    p.addCurve(to:pt(-132,-410),control1:pt(-270,-410),control2:pt(-224,-410))
    p.closeSubpath()
    c.addPath(p);c.setFillColor(CGColor(gray:1,alpha:1));c.fillPath()
    c.addPath(p);c.clip()
    if small {c.scaleBy(x:1.045,y:1.045)}
    c.translateBy(x:0,y:5)
    p=CGMutablePath()
    for d:F in [-1,1] {
        func toe(_ x:F,_ y:F,_ rx:F,_ ry:F,_ angle:F) {
            let t=CGAffineTransform(translationX:x*d,y:y).rotated(by:d*angle*F.pi/180)
            p.addEllipse(in:CGRect(x:-rx,y:-ry,width:2*rx,height:2*ry),transform:t)
        }
        toe(87,-182,small ? 64:69,small ? 88:94,10)
        toe(231,small ? -62:-58,small ? 60:64,small ? 78:84,29)
    }
    p.move(to:pt(0,-48))
    p.addCurve(to:pt(145,58),control1:pt(71,-48),control2:pt(99,8))
    p.addCurve(to:pt(211,178),control1:pt(183,99),control2:pt(211,130))
    p.addCurve(to:pt(116,266),control1:pt(211,234),control2:pt(170,266))
    p.addCurve(to:pt(0,246),control1:pt(73,266),control2:pt(43,246))
    p.addCurve(to:pt(-116,266),control1:pt(-43,246),control2:pt(-73,266))
    p.addCurve(to:pt(-211,178),control1:pt(-170,266),control2:pt(-211,234))
    p.addCurve(to:pt(-145,58),control1:pt(-211,130),control2:pt(-183,99))
    p.addCurve(to:pt(0,-48),control1:pt(-99,8),control2:pt(-71,-48))
    p.closeSubpath()
    c.addPath(p);c.setFillColor(CGColor(gray:0,alpha:1));c.fillPath()
}

func preview(_ dir:String) {
    let c=bitmap(1024,280)
    c.setFillColor(color(0xfff2d8));c.fill(.init(x:0,y:0,width:512,height:280))
    c.setFillColor(color(0x223049));c.fill(.init(x:512,y:0,width:512,height:280))
    for i in 0...3 {
        var m=Motion()
        switch i {
        case 1: m.yaw=1.49;m.speed=1;m.runBlend=1;m.moving=1;m.stride=70;m.beat=2.45;m.runPhase=0.38
        case 2: m.yaw=0;m.click(right:true);m.sinceTap=0.13;m.right.age=0.13;m.right.reach=0.98;m.right.contact=1
        case 3: m.sit=1;m.sleep=1;m.eyelids=1;m.idle=IdleLife.firstDraw+IdleLife.nodOff+IdleLife.fallAsleep+2.7;m.restClock=2.7;m.beat=3.5
        default:break
        }
        c.saveGState();c.translateBy(x:F(128+256*i),y:130);c.scaleBy(x:1,y:-1);drawCat(c,still(m),2.6);c.restoreGState()
    }
    save(c,"动作预览.png")
    for n in [16,32,128,256,512] {
        for factor in 1...2 {
            let w=n*factor
            let a=bitmap(w,w)
            drawPawIcon(a,w)
            let suffix=factor==2 ? "@2x":""
            save(a,"\(dir)/icon_\(n)x\(n)\(suffix).png")
        }
    }
    var m=Motion()
    let screen=CGRect(x:-1280,y:0,width:1280,height:800)
    for destination in [CGPoint(x:-1279,y:1),CGPoint(x:-1,y:799),CGPoint(x:-500,y:350)] {
        for _ in 0..<90 { m.step(to:destination,dt:1/60,size:1,bounds:screen,held:false) }
        precondition(screen.insetBy(dx:33,dy:33).contains(m.pos))
    }
    m.life=IdleLife(seed:idleSeed(.yawn))
    for _ in 0..<480 {m.step(to:m.last,dt:1/60,size:1,bounds:screen,held:false)}
    precondition(m.sleep>0.99)
    m.click(right:true);precondition(m.idle==0 && m.side==1)
    m.mode = .quick
    m.step(to:.init(x:-700,y:500),dt:1/60,size:1,bounds:screen,held:false)
    for _ in 0..<30 {m.step(to:m.last,dt:1/60,size:1,bounds:screen,held:false)};precondition(abs(m.pos.x+654)<0.1)
    var crossing=Motion()
    var minimum:F=1
    for i in 0..<120 {
        crossing.step(to:pt(-1100+F(i)*4.5,700-F(i)*3.6),dt:1/120,size:1,bounds:screen,held:false)
        minimum=min(minimum,crossing.opacity)
    }
    for _ in 0..<95 {crossing.step(to:crossing.last,dt:1/120,size:1,bounds:screen,held:false)}
    print("Diagonal crossing opacity:",minimum,"rest:",crossing.opacity)
    precondition(minimum<0.4 && crossing.opacity>0.99)
    print("Motion tests passed")
}

// Reproducible, synthetic input only. Screen content is never captured.
func pathPoint(_ t:F)->CGPoint {
    let path:[(F,F,F)] = [(0,241,186),(0.45,241,186),(1.23,463,232),(1.82,292,115),(2.43,147,209),(2.95,239,195),(3.9,239,195),(4.4,386,180),(4.85,241,186),(14.5,241,186)]
    for i in 1..<path.count {
        let (t1,x1,y1)=path[i],(t0,x0,y0)=path[i-1]
        if t<=t1 {let u=ease((t-t0)/(t1-t0));return pt(mix(x0,x1,u),mix(y0,y1,u))}
    }
    return pt(241,186)
}
func cadenceTest(){
    let area=CGRect(x:0,y:0,width:640,height:360)
    var slow=Motion(),fast=Motion(),peak:F=0,largestStep:F=0
    slow.life=IdleLife(seed:14);fast.life=slow.life
    // Both displays must select the same actions for the same input.
    for i in 0...870 {
        let t=F(i)/60
        let start=slow.pos
        slow.step(to:pathPoint(t),dt:1/60,size:1,bounds:area,held:false)
        if i>0 {
            fast.step(to:pathPoint(t-1/120),dt:1/120,size:1,bounds:area,held:false)
            largestStep=max(largestStep,hypot(slow.pos.x-start.x,slow.pos.y-start.y))
        }
        fast.step(to:pathPoint(t),dt:1/120,size:1,bounds:area,held:false)
        peak=max(peak,hypot(slow.pos.x-fast.pos.x,slow.pos.y-fast.pos.y))
    }
    print("60/120 Hz max position difference (pt):",peak,"Max 60 Hz step:",largestStep)
    precondition(peak<3 && largestStep<15 && slow.life.action==fast.life.action && abs(slow.sleep-fast.sleep)<0.02)
}
func film() {
    let area=CGRect(x:0,y:0,width:640,height:360)
    var cat=Motion()
    let c=bitmap(1280,720)
    c.scaleBy(x:2,y:2)
    let gradient=CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB)!,colors:[color(0xfff9e9),color(0xf6e5c6)] as CFArray,locations:[0,1])!
    for frame in 0..<870 {
        autoreleasepool {
            let t=F(frame)/60
            let p=pathPoint(t)
            if frame==191 || frame==225 {cat.click(right:frame==225)}
            cat.step(to:p,dt:1/60,size:1.52,bounds:area,held:false)
            c.drawLinearGradient(gradient,start:pt(0,360),end:pt(640,0),options:[])
            c.saveGState();c.translateBy(x:p.x,y:p.y);c.scaleBy(x:1,y:-1)
            c.setLineJoin(.round)
            let arrow=[pt(0,0),pt(0,22),pt(5.4,16.7),pt(9.8,26),pt(14.2,24),pt(9.7,14.5),pt(17.5,14.2)]
            c.addLines(between:arrow);c.closePath();stroke(c,white,3)
            fillPath(c,arrow,ink);c.restoreGState()
            c.saveGState();c.translateBy(x:cat.pos.x,y:cat.pos.y);c.scaleBy(x:1,y:-1)
            drawCat(c,cat,1.52);c.restoreGState()
            FileHandle.standardOutput.write(Data(bytesNoCopy:c.data!,count:c.bytesPerRow*c.height,deallocator:.none))
        }
    }
}

// Same trajectory and camera for all comparison renders. Coordinates in points.
func trial(_ t:F)->CGPoint {
    if t<2 {return pt(300+72*t,450)}
    if t<3.5 {return pt(444+342*(t-2),450)}
    if t<4.6 {return pt(957-342*(t-3.5),450)}
    let angle = min(1,(t-4.6)/3)*tau
    return pt(580.8-99*sin(angle), 450+99*(1-cos(angle)))
}
func review(_ name:String) {
    let area=CGRect(x:0,y:0,width:1450,height:970)
    var m=Motion()
    let c=bitmap(1440,900)
    let selection=[100,112,124,136,148,302,309,316,323,330,420,428,436,444,452,572,640,722,815,895,920,933,948,987,1060]
    for i in 0...1080 {
        let t=F(i)/120
        m.step(to:trial(t),dt:1/120,size:1,bounds:area,held:false)
        if let idx=selection.firstIndex(of:i) {
            let x=F(idx%5)*288,y=720-F(idx/5)*180
            c.saveGState(); c.translateBy(x:x,y:y)
            c.setFillColor(color(idx%2==0 ? 0xf7eedc:0xdce7ef)); c.fill(CGRect(x:0,y:0,width:288,height:180))
            c.translateBy(x:144,y:90);c.scaleBy(x:1,y:-1)
            drawCat(c,m,2.25);c.restoreGState()
        }
    }
    save(c,name+".png")
}

func locomotionChecks() {
    directionalChecks()
    let bounds=CGRect(x:-4000,y:-1500,width:8000,height:3000)
    for hz in [60,120] {
        for speed:F in [72,342] {
            var m=Motion(), count=0, simultaneousAir=0, maxSlip:F=0
            var last=[CGPoint?](repeating:nil,count:4)
            var contacts=Set<Int>()
            for i in 0..<hz*4 {
                let t=F(i)/F(hz)
                m.step(to:pt(t*speed,0),dt:1/F(hz),size:1,bounds:bounds,held:false)
                guard i>hz else {continue}
                var air=0
                for n in 0..<4 {
                    let foot=Paw.sample(n,m)
                    let onGround=foot.height<0.001
                    if !onGround {air+=1;last[n]=nil;continue}
                    let f=m.footBase(n,foot)
                    let p=pt(m.pos.x+f.x+m.paws[n].offset.x,m.pos.y-f.y-m.paws[n].offset.y)
                    if let prev=last[n] {
                        count+=1;maxSlip=max(maxSlip,hypot(prev.x-p.x,prev.y-p.y))
                    } else {contacts.insert(n)}
                    last[n]=p
                }
                if air==4 {simultaneousAir+=1}
            }
            print("hz",hz,"speed",speed,"planted pairs",count,"max slip (pt/frame)",maxSlip,"air frames",simultaneousAir)
            precondition(count>40 && contacts.count==4 && (simultaneousAir>0)==(speed>180))
        }
        var m=Motion(), maxRotation:F=0, maxTip:F=0, peakLag:F=0
        var previous=CGPoint.zero
        for i in 0...hz*9 {
            let time=F(i)/F(hz),before=m.yaw
            m.step(to:trial(time),dt:1/F(hz),size:1,bounds:bounds,held:false)
            let tip=m.tail.points(.zero,m.depth).last!
            if i>0 {
                maxRotation=max(maxRotation,abs(m.yaw-before)*360/tau)
                maxTip=max(maxTip,hypot(tip.x-previous.x,tip.y-previous.y))
                if time>3.5 && time<4.4 {peakLag=max(peakLag,abs(m.tail.chain.last!.yaw-m.tail.chain[0].yaw))}
            }
            previous=tip
            precondition(tip.x.isFinite && tip.y.isFinite && abs(m.spin)<=15.001)
        }
        print("hz",hz,"peak degrees/frame",maxRotation,"peak relative tip step",maxTip,"turn lag (rad)",peakLag)
        precondition(peakLag>0.4 && maxRotation<15)
    }
}

// Measure contact at standard desktop scale across the axes, including high-speed input.
func directionalChecks() {
    let bounds=CGRect(x:-5000,y:-5000,width:10000,height:10000)
    let size:F=0.84, dt:F=1/120
    var worstSlip:F=0, worstDrift:F=0
    for speed:F in [72,240,600] {
        for direction in [pt(0,1),pt(0,-1),pt(1,0),pt(-1,0)] {
            var m=Motion()
            var previous=[CGPoint?](repeating:nil,count:4), pairs=0
            for i in 0...360 {
                let d=F(i)*dt*speed
                m.step(to:pt(direction.x*d,direction.y*d),dt:dt,size:size,bounds:bounds,held:false)
                if i<=120 {continue}
                precondition(m.galloping == (speed>175))
                for j in 0..<4 {
                    let paw=Paw.sample(j,m)
                    if paw.height>0.001 {previous[j]=nil;continue}
                    let g=m.footBase(j,paw), lock=m.paws[j].offset
                    let x=m.pos.x+(g.x+lock.x)*size,y=m.pos.y-(21.5+g.y+lock.y)*size
                    if let prev=previous[j] {
                        worstSlip=max(worstSlip,hypot(x-prev.x,y-prev.y));pairs+=1
                    }
                    previous[j]=pt(x,y)
                }
            }
            precondition(pairs>20)
            let stopped=m.yaw
            for _ in 0..<120 {
                m.step(to:m.last,dt:dt,size:size,bounds:bounds,held:false)
                worstDrift=max(worstDrift,abs(m.yaw-stopped)*360/tau)
            }
        }
    }
    print("Standard scale 4 directions at 72/240/600 pt/s, peak planted slip:",worstSlip,"pt/frame, stop drift:",worstDrift,"degrees")
    precondition(worstSlip<0.01 && worstDrift<0.1)
    var edge=Motion()
    for i in 0...360 {
        let old=edge.pos.x
        edge.step(to:pt(4800+F(i)/2,0),dt:dt,size:size,bounds:bounds,held:false)
        precondition(edge.pos.x>=old-0.0001)
    }
}

func interactionChecks() {
    gestureChecks()
    let box=CGRect(x:0,y:0,width:1800,height:900)
    let start=pt(420,470),end=pt(780,470)
    for hz in [60,120] {
        let dt=1/F(hz)
        var delays=[F]()
        for mode in FollowMode.allCases {
            var m=Motion();m.mode=mode;m.life=IdleLife(seed:idleSeed(.yawn))
            m.step(to:start,dt:dt,size:0.84,bounds:box,held:false)
            let target=m.pos.x+360
            var delay:F=0, last=m.pos.x
            for i in 1...2*hz {
                m.step(to:end,dt:dt,size:0.84,bounds:box,held:false)
                if target-m.pos.x<36 && delay==0 {delay=F(i)*dt}
                precondition(m.pos.x>=last-0.0001 && m.pos.x<=target+0.001)
                last=m.pos.x
            }
            precondition(delay>0 && abs(last-target)<0.05)
            delays.append(delay)
            for i in 1...hz*8 {
                m.step(to:end,dt:dt,size:0.84,bounds:box,held:false)
                if i==2*hz {precondition(m.sit>0.99 && m.sleep==0)}
                if i==6*hz {precondition(m.sit>0.99 && m.sleep>0.8 && m.sleep<0.9)}
            }
            precondition(m.sleep>0.99 && m.eyelids>0.99)
            m.click(right:false)
            var peak:F=0, eyesOpen:F=0
            for i in 1...hz {
                m.step(to:end,dt:dt,size:0.84,bounds:box,held:false)
                if eyesOpen==0 && m.eyelids<0.1 {eyesOpen=F(i)*dt}
                peak=max(peak,m.left.contact*(1-ease((m.sleep-0.025)/0.56)))
                precondition(m.right.reach==0)
            }
            precondition(peak>0.88 && m.sleep==0 && m.tap==0 && eyesOpen>0 && eyesOpen<0.085)
        }
        print("90% of 360pt move, Hz",hz,"quick, regular, slow (s)",delays)
        precondition(delays[0]<delays[1] && delays[1]<delays[2] && delays[2]<0.5)
        for at:F in [5.21,6.55,7.63,8.41,9.1] {
            var cat=Motion();cat.life=IdleLife(seed:idleSeed(.yawn))
            for _ in 0..<Int(at*F(hz)) {cat.step(to:start,dt:dt,size:1,bounds:box,held:false)}
            precondition(cat.sleep>0)
            for _ in 0..<hz/3 {
                let before=cat.sleep
                cat.step(to:end,dt:dt,size:1,bounds:box,held:false)
                precondition(cat.sleep<=before && before-cat.sleep<0.08)
            }
            precondition(cat.sleep==0 && cat.eyelids<0.001)
        }
        var cat=Motion(),hits=[0,0]
        for i in 0..<hz*2 {
            if i==0 || i==hz/8 || i==hz/2 || i==hz*3/4 {cat.click(right:i>=hz/2)}
            let prior=[cat.left,cat.right]
            cat.step(to:start,dt:dt,size:1,bounds:box,held:i>=hz*3/4 && i<hz*5/4)
            for j in 0...1 {
                let next=j==0 ? cat.left:cat.right
                if prior[j].contact<0.7 && next.contact>=0.7 {hits[j]+=1}
                precondition(abs(next.reach-prior[j].reach)<0.42)
            }
            if i==hz*6/5 {precondition(cat.grip==0 && cat.left.reach<0.001)}
        }
        print("Impacts, left/right",hits)
        precondition(hits==[2,2] && cat.tap<0.001)
    }
}

func gestureChecks() {
    idleChecks()
    idlePoseChecks()
    middleButtonChecks()
    wheelChecks()
    missedFrameChecks()
    returnChecks()
    releaseChecks()
    pickupChecks()
    suspensionChecks()
    let area=CGRect(x:0,y:0,width:1440,height:900)
    let center=pt(630,440)
    for hz in [60,120] {
        let dt=1/F(hz)
        var nap=Motion();nap.life=IdleLife(seed:idleSeed(.yawn))
        for i in 0..<hz*10 {
            nap.pointer(to:center,dt:dt,size:0.84,bounds:area,buttons:0)
            if i==hz*3/2 {precondition(nap.sit>0.99 && nap.sleep==0)}
            if i==hz*4 {precondition(nap.sit==1 && nap.sleep==0)}
            if i==hz*7 {precondition(nap.sit==1 && nap.sleep>0.55 && nap.sleep<0.60)}
            if i==hz*8 {precondition(nap.sleep<0.90 && nap.eyelids>0.99)}
        }
        nap.pointer(to:pt(633,440),dt:dt,size:0.84,bounds:area,buttons:0)
        precondition(nap.sleep==1)
        for i in 0..<hz/2 {
            nap.pointer(to:pt(640,440),dt:dt,size:0.84,bounds:area,buttons:0)
            if i==hz/3 {precondition(nap.sleep==0 && nap.sit==0)}
        }
        var stamp=Motion()
        var maxHeight:F=0, impact:F=0
        for i in 0..<hz {
            stamp.pointer(to:center,dt:dt,size:0.84,bounds:area,buttons:i<hz/10 ? 1:0)
            maxHeight=max(maxHeight,13.4*stamp.left.arch)
            impact=max(impact,stamp.left.contact)
            precondition(stamp.right.reach==0 && stamp.grip==0)
            if stamp.left.contact>0.8 {precondition(stamp.left.arch<0.12)}
        }
        print("Hz",hz,"lift / contact",maxHeight,impact)
        precondition(maxHeight>11 && impact>0.88 && stamp.tap==0)
        for mode in FollowMode.allCases {
            for size:F in [0.58,0.84,1.18] {
                var m=Motion(),swingMin:F=0,swingMax:F=0,land:F=0
                for i in 0...hz*3 {
                    let t=F(i)*dt
                    let p=pt(630+350*ease((t-0.25)/0.6)-460*ease((t-0.95)/0.72),440+100*ease(t-0.4))
                    m.mode=mode
                    m.pointer(to:p,dt:dt,size:size,bounds:area,buttons:t<2 ? 1:0)
                    precondition(m.tap==0 && m.left.contact==0 && m.right.contact==0)
                    if t<0.25 {precondition(m.grip==0)}
                    if t>0.48 && t<2 {
                        precondition(m.grip>0.999)
                        let d=hypot(p.x-m.presented.x-9*size,p.y-m.presented.y-29*size)
                        precondition(d<0.001)
                    }
                    swingMin=min(swingMin,m.carry.angle);swingMax=max(swingMax,m.carry.angle)
                    land=max(land,m.carry.landing)
                }
                precondition(land>0.95 && m.grip==0 && abs(m.carry.angle)<0.001)
                precondition(swingMin < -0.1 && swingMax>0.1)
                for p in [pt(1,1),pt(1439,899),pt(1,899),pt(1439,1)] {
                    for _ in 0..<hz {m.pointer(to:p,dt:dt,size:size,bounds:area,buttons:1)}
                    precondition(area.insetBy(dx:49*size,dy:49*size).contains(m.presented))
                }
            }
        }
        print("Sit, curl, wake, stamp, pickup, anchor, reversal, edges and release passed at",hz,"Hz")
    }
}

// Screen coordinates y up. Check the projected face as well as the internal yaw.
func suspensionChecks() {
    let area=CGRect(x:-6000,y:-6000,width:12000,height:12000)
    func error(_ a:F,_ b:F)->F {abs(atan2(sin(a-b),cos(a-b)))}
    for hz in [60,120] {
        let dt=1/F(hz)
        var steady=[F](), height=[F]()
        for k in 0..<8 {
            var m=Motion()
            let yaw=F(k)*tau/8
            for i in 0...hz*3/2 {
                let d=400*F(i)*dt
                m.pointer(to:pt(d*sin(yaw),-d*cos(yaw)),dt:dt,size:0.84,bounds:area,buttons:1)
            }
            let pose=SuspendedPose(m)
            let look=atan2(sin(pose.look),cos(pose.look))
            precondition(m.grip==1 && error(yaw,m.yaw)<0.01 && error(look,yaw)<0.34)
            steady.append((look*360/tau).rounded())
            height.append(pose.leg(0).toe.y)
            let p=m.last
            for i in 0...hz {
                let offset=F(i%3)-1
                m.pointer(to:pt(p.x+offset,p.y-offset),dt:dt,size:0.84,bounds:area,buttons:1)
                precondition(error(m.yaw,yaw)<0.06)
            }
        }
        print("Hz",hz,"8 projected headings in degrees from down",steady,"up vs down toe height difference",height[4]-height[0])
        precondition(height[4]-height[0]>7)
        var m=Motion(), headTime:F=0, bodyTime:F=0, eyeTime:F=0
        var swing:F=0, hip:F=0, rebound:F=0, tip:F=0
        for i in 0...hz*4 {
            let t=F(i)*dt
            let p=pt(400*max(0,min(t,2-t)),0)
            m.pointer(to:p,dt:dt,size:0.84,bounds:area,buttons:t<3 ? 1:0)
            let h=m.carry
            if t>1 && t<2 {
                if eyeTime==0 && h.gaze.x<0 {eyeTime=t-1}
                if headTime==0 && sin(SuspendedPose(m).look)<0 {headTime=t-1}
                if bodyTime==0 && m.drift<0 {bodyTime=t-1}
                if h.angle<0 && h.hip.value>0 {swing=max(swing,h.hip.value)}
                if h.hip.value<0 && h.legs[0].value>0 {hip=max(hip,h.legs[0].value)}
            }
            if t>2 && t<3 {
                rebound=max(rebound,h.angle)
                if h.hip.value>0 {tip=max(tip,-h.tail.value)}
            }
            if abs(t-3.14)<dt/2 {precondition(h.footGrip(true)==0 && h.footGrip(false)>0)}
        }
        print("Eyes/head/body reversal (s)",eyeTime,headTime,bodyTime,"lag/return",swing,hip,tip,rebound)
        precondition(eyeTime>0 && eyeTime<headTime && headTime<bodyTime && bodyTime<0.25)
        precondition(swing>0.05 && hip>0.025 && tip>0.03 && rebound>0.015)
        precondition(m.tap==0 && m.grip==0 && m.carry.rebound==0)
        for sign:F in [-1,1] {
            var turn=Motion(), maxTurn:F=0, maxTip:F=0, maxExtent:F=0
            var lastTip=CGPoint.zero
            for i in 0...hz*7 {
                let t=F(i)*dt
                let angle=sign*t*tau/2
                let p=pt(155*cos(angle),155*sin(angle))
                let prev=SuspendedPose(turn).look
                turn.pointer(to:p,dt:dt,size:1.18,bounds:area,buttons:t<6.5 ? 1:0)
                let pose=SuspendedPose(turn)
                let tail=pose.tailPoints()
                if t>1 && t<6.5 {
                    precondition(error(turn.yaw,angle+(sign>0 ? F.pi:0))<0.7)
                    maxTip=max(maxTip,hypot(tail.last!.x-lastTip.x,tail.last!.y-lastTip.y))
                    for q in tail {maxExtent=max(maxExtent,abs(q.x),abs(q.y))}
                }
                if t>0.7 {maxTurn=max(maxTurn,error(pose.look,prev)*360/tau)}
                lastTip=tail.last!
            }
            print("Circle",sign,"max degrees/frame, tail step, extent",maxTurn,maxTip,maxExtent)
            precondition(maxTurn<12 && maxTip<10 && maxExtent<65 && turn.grip==0)
        }
    }
}

// The centre still follows the V8 pointer spring. Measure the additional
// screen-space rise of the paws while the cursor is held steady.
func pickupChecks() {
    let area=CGRect(x:0,y:0,width:1600,height:1000)
    for hz in [60,120] {
        let dt:F=1/F(hz)
        var m=Motion(), fore:F=0, rear:F=0, press:F=0, droop:F=0, recovery:F=0
        m.yaw=F.pi/2; m.heading=m.yaw
        for i in 0..<hz {
            m.pointer(to:pt(i>2 ? 706:700,500),dt:dt,size:0.84,bounds:area,buttons:1)
            let h=m.carry, pickup=Pickup(h)
            if !h.active {precondition(pickup.load==0 && pickup.hipY==0); continue}
            let pose=SuspendedPose(m)
            let dy=(m.presented.y-m.pos.y)/0.84
            func height(_ j:Int)->F {
                let foot=Paw.sample(j,m)
                let floor=21.5+m.footBase(j,foot).y+m.paws[j].offset.y-foot.height
                let y=mix(floor,pose.leg(j).toe.y,h.grip)
                return floor+dy-pickup.pawY(j>=2,y,floor,h.grip)
            }
            if fore==0 && height(2)>2 {fore=h.pickupAge}
            if rear==0 && height(0)>2 {rear=h.pickupAge}
            if h.pickupAge<0.083 {precondition(height(0) > -0.4)}
            press=max(press,pickup.chestY-dy)
            if h.pickupAge>0.22 {
                droop=max(droop,pickup.hipY)
                if h.pickupAge>0.30 {recovery=min(recovery,pickup.hipY)}
            }
        }
        print("Hz",hz,"fore/rear lift (s)",fore,rear,"press, settle, rebound",press,droop,recovery)
        precondition(press>1 && fore>0 && rear-fore>0.025 && rear<0.17)
        precondition(droop>1.8 && recovery < -0.4 && Pickup(m.carry).hipY==0)
        // Drop during each stage. The pose must fade to zero, without a stamp.
        for at:F in [0.017,0.045,0.080,0.116,0.145,0.18,0.23,0.27,0.35,0.6] {
            var cat=Motion(), released=false
            for i in 0..<hz*2 {
                let before=Pickup(cat.carry)
                if cat.carry.active && cat.carry.pickupAge>=at {released=true}
                let p=pt(580+min(F(i)*dt*170,180),470)
                cat.pointer(to:p,dt:dt,size:0.84,bounds:area,buttons:released ? 0:1)
                let now=Pickup(cat.carry)
                if released {
                    precondition(!cat.carry.active && cat.tap==0)
                    precondition(abs(now.hipY)<=abs(before.hipY)+0.0001)
                    precondition(abs(now.chestY)<=abs(before.chestY)+0.0001)
                }
            }
            precondition(released && cat.grip==0 && Pickup(cat.carry).hipY==0 && cat.carry.rebound==0)
        }
    }
}

// Same release point for every trajectory. The tests use AppKit coordinates
// and real button transitions, including an extra pointer move after release.
func releaseChecks() {
    let area=CGRect(x:-1300,y:-1000,width:2600,height:2000)
    let centre=pt(0,0)
    for hz in [60,120] {
        let dt=1/F(hz)
        func gesture(_ speed:F,_ axis:CGPoint,_ size:F,_ mode:FollowMode,
                     stop:F=0,at p:CGPoint = .zero,burst:F=0.115)->Motion {
            var cat=Motion()
            cat.mode=mode
            let steps=hz
            for i in 0...steps {
                let t=F(i-steps)*dt
                let d=28*(ease((t+0.97)/0.31)-1)+speed*max(-burst,min(0,t+stop))
                cat.pointer(to:pt(p.x+axis.x*d,p.y+axis.y*d),dt:dt,size:size,bounds:area,buttons:i<steps ? 1:0)
            }
            return cat
        }
        var worst:F=0,steps:F=0
        for mode in FollowMode.allCases {
            for size:F in [0.58,0.84,1.18] {
                var m=gesture(250,pt(-1,0),size,mode)
                precondition(m.release.active && !m.release.thrown)
                let cycle=m.walkPhase
                var maxWalk:F=0
                for _ in 0..<hz*2 {
                    m.pointer(to:centre,dt:dt,size:size,bounds:area,buttons:0)
                    if (0.126...0.337).contains(m.release.age) {
                        worst=max(worst,hypot(m.presented.x,m.presented.y+44*size))
                        precondition(m.moving<0.01)
                    }
                    maxWalk=max(maxWalk,m.moving)
                    precondition(m.tap==0 && m.runBlend<0.01 && m.sleep==0)
                }
                steps=m.walkPhase-cycle
                precondition(worst<0.001 && steps>0.95 && maxWalk>0.9 && !m.release.active)
                precondition(hypot(m.pos.x-46*size,m.pos.y+37*size)<0.05)
            }
        }
        print("Set-down Hz",hz,"peak drift",worst,"walk cycles",steps)
        let axis=pt(1,0)
        for m in [gesture(920,axis,0.84,.regular),gesture(2400,axis,0.84,.regular,stop:0.09),
                  gesture(3600,axis,0.84,.regular,burst:0.008)] {
            precondition(m.release.active && !m.release.thrown)
        }
        for sign:F in [-1,1] {
            let dir=pt(sign,0)
            for delay:F in [0.016,0.033,0.050] {
                let late=gesture(1580,dir,0.84,.regular,stop:delay)
                precondition(late.release.thrown && late.release.sign==sign)
            }
            let quick=gesture(1830,dir,0.84,.regular,burst:0.038)
            precondition(quick.release.thrown && quick.release.sign==sign)
            let alongEdge=gesture(1630,pt(sign,0.12),0.84,.regular,at:pt(0,area.maxY-2))
            precondition(alongEdge.release.thrown && alongEdge.release.end.y<=area.maxY-53*0.84)
        }
        print("Both sides, short flicks, delayed releases and near-horizontal edge throws passed",hz,"Hz")
        var placed=gesture(0,axis,0.84,.regular)
        for _ in 0..<hz/4 {
            placed.pointer(to:pt(173,109),dt:dt,size:0.84,bounds:area,buttons:0)
        }
        precondition(abs(placed.presented.x)<0.001 && abs(placed.presented.y+44*0.84)<0.001)
        var worstReturn:F=0, maxSpin:F=0
        for k in 0..<8 {
            let u=F(k)*tau/8,dir=pt(cos(u),sin(u))
            for speed:F in [1530,2630] {
                let size:F=k%2==0 ? 0.84:1.18
                var m=gesture(speed,dir,size,FollowMode.allCases[k%3])
                let r=m.release
                precondition(r.thrown && r.turns==(speed<2000 ? 2:3))
                let distance=hypot(r.end.x-r.origin.x,r.end.y-r.origin.y)
                precondition(abs((r.end.x-r.origin.x)*dir.x+(r.end.y-r.origin.y)*dir.y-distance)<0.01)
                var high:F=0,peakRun:F=0,rot:F=0
                let home=pt(-47,52)
                for _ in 0..<hz*4 {
                    let before=m.release.rotation
                    m.pointer(to:home,dt:dt,size:size,bounds:area,buttons:0)
                    precondition(m.tap==0 && area.insetBy(dx:50*size,dy:50*size).contains(m.presented))
                    if m.release.active {precondition(m.sit==0)}
                    high=max(high,m.release.height)
                    peakRun=max(peakRun,m.runBlend)
                    rot=max(rot,abs(m.release.rotation))
                    maxSpin=max(maxSpin,abs(m.release.rotation-before))
                }
                worstReturn=max(worstReturn,hypot(m.pos.x-home.x-46*size,m.pos.y-home.y+37*size))
                precondition(!m.release.active && peakRun>0.94 && high>40 && abs(rot-F(r.turns)*tau)<0.001)
            }
        }
        print("Flick Hz",hz,"worst return error",worstReturn,"peak radians per frame",maxSpin)
        precondition(worstReturn<0.02 && maxSpin<0.60)
        for offset:F in [1,75,170,322] {
            let p=pt(area.maxX-offset,area.maxY-88)
            var cat=gesture(2200,pt(1,0),0.84,.regular,at:p)
            if offset<100 {precondition(!cat.release.thrown)}
            for _ in 0..<hz*4 {
                cat.pointer(to:p,dt:dt,size:0.84,bounds:area,buttons:0)
                precondition(area.insetBy(dx:52*0.84,dy:52*0.84).contains(cat.presented))
            }
        }
        for at:F in [0.09,0.42,0.75,1.35] {
            var m=gesture(1800,axis,0.84,.regular)
            for i in 0..<Int(at*F(hz))+hz {
                let t=F(i)*dt
                m.pointer(to:pt(105*max(0,t-at),0),dt:dt,size:0.84,bounds:area,buttons:t<at ? 0:1)
            }
            precondition(!m.release.active && m.grip==1 && m.carry.active)
        }
        print("Stops, one-frame spike, edge, moving target and re-grab checks passed")
    }
}

// Force an isolated missed deadline during a real button-up trajectory.
func missedFrameChecks() {
    let box=CGRect(x:-1600,y:-1000,width:3200,height:2000)
    let size:F=0.84
    for hz in [60,120] {
        let dt=1/F(hz)
        for sign:F in [-1,1] {
            var start=Motion()
            for i in -hz...0 {
                let t=F(i)*dt
                let x=48*(ease((t+0.92)/0.27)-1)+(sign>0 ? 1710:2560)*max(-0.125,t)
                start.pointer(to:pt(x*sign,0),dt:dt,size:size,bounds:box,buttons:i<0 ? 1:0)
            }
            let r=start.release
            precondition(r.thrown)
            let until=r.flightTime+0.06
            while start.release.age<until {start.pointer(to:.zero,dt:dt,size:size,bounds:box,buttons:0)}
            for gap:F in [0.054,0.080] {
                var m=start,peak:F=0,elapsed:F=0
                for i in 0..<hz/2 {
                    let frame=i==0 ? gap:dt
                    let old=m.release.rotation
                    m.pointer(to:.zero,dt:frame,size:size,bounds:box,buttons:0)
                    elapsed+=frame
                    let step=(m.release.rotation-old)*sign
                    precondition(step >= -0.000001)
                    peak=max(peak,step)
                    if i==0 {
                        precondition(m.release.deferred>0.01)
                        var caught=m
                        caught.pointer(to:pt(6,4),dt:dt,size:size,bounds:box,buttons:1)
                        precondition(caught.release.deferred==0 && caught.release.cancelled)
                    }
                }
                precondition(peak<dt*40 && m.release.deferred<0.0001)
                precondition(abs(m.release.age-start.release.age-elapsed)<0.0001)
            }
            var unroll=r
            unroll.age=r.rollEnd
            precondition(unroll.foreFold<unroll.headFold && unroll.headFold<unroll.rearFold)
            unroll.age+=0.1
            precondition(unroll.foreFold==0 && unroll.headFold<0.3 && unroll.rearFold>0.55)
            unroll.age=r.rollEnd+0.33
            precondition(unroll.tuck==0 && unroll.fold(0.062,0.293)==0 && unroll.brace==0)
            var before=r,after=r,touch=r
            touch.age=r.flightTime;before.age=touch.age-0.0001;after.age=touch.age+0.0001
            let a=before.scriptedPoint,b=after.scriptedPoint,c=touch.scriptedPoint
            let v0=hypot(c.x-a.x,c.y-a.y), v1=hypot(b.x-c.x,b.y-c.y)
            precondition(abs(v1/v0-1)<0.002 && abs(after.rotation+before.rotation-2*touch.rotation)<0.0001)
        }
        print("Touchdown, unfolding, 54/80 ms recovery and re-grab passed at",hz,"Hz")
    }
}

// Replay identical pointer input while moving, before ownership can transfer
// to Carry. Compare rendered centres (not the spring hidden under the grip).
func returnChecks() {
    let area=CGRect(x:-1600,y:-1000,width:3200,height:2000)
    let scale:F=0.84
    for hz in [60,120] {
        let dt=1/F(hz)
        var seed=Motion()
        for i in -hz...0 {
            let t=F(i)*dt
            let x=48*(ease((t+0.92)/0.27)-1)+1710*max(-0.125,t)
            seed.pointer(to:pt(x,0),dt:dt,size:scale,bounds:area,buttons:i<0 ? 1:0)
        }
        precondition(seed.release.thrown)
        while seed.release.active && seed.release.age<=seed.release.walkAt+0.40 {
            seed.pointer(to:.zero,dt:dt,size:scale,bounds:area,buttons:0)
        }
        precondition(seed.release.returning && seed.vx < -350)
        var peak:F=0,skid:F=0
        for mode in FollowMode.allCases {
            for scene in 0...5 {
                var m=seed
                m.mode=mode
                var support=false,walked=false,planted=false,stamp=false
                // On a long reversal the cat now runs the entire path instead
                // of switching to the cursor spring before reaching the goal.
                let frames=scene==5 ? 7*hz/2 : 3*hz
                for i in 1...frames {
                    let t=F(i)*dt
                    let before=m.presented
                    let p:CGPoint
                    switch scene {
                    case 1: p=pt(448*ease(t/0.12),0)                // reverse
                    case 2: p=pt(0,330*ease(t/0.09))                // turn
                    case 3: p=pt(90*t,0)                            // re-grab
                    case 4: p=pt(35*ease(t/0.12),0)                 // short tap
                    case 5: p=pt(-1090*ease(t/1.6),0)               // prolonged chase
                    default:p = .zero
                    }
                    let held=scene==3 || (scene==4 && t<0.11)
                    m.pointer(to:p,dt:dt,size:scale,bounds:area,buttons:held ? 1:0)
                    let travel=hypot(m.presented.x-before.x,m.presented.y-before.y)
                    if scene==3 && t<0.21 {peak=max(peak,travel)}
                    if (scene==1 || scene==2) && t<0.6 && hypot(m.vx,m.vy)>65 {
                        let offset=m.yaw-atan2(m.vx,-m.vy)
                        skid=max(skid,abs(atan2(sin(offset),cos(offset)))*360/tau)
                    }
                    if scene==5 {
                        precondition(travel<=581*scale*dt)
                        if i==3*hz {precondition(hypot(m.pos.x-p.x-46*scale,m.pos.y-p.y+37*scale)<1)}
                    }
                    if scene==0 {
                        walked = walked || (m.moving>0.95 && m.runBlend<0.4 && abs(m.vx)>115)
                        planted = planted || (walked && m.weight.brace>0.6 && m.runBlend<0.1)
                    }
                    if m.pivot.amount>0.8 {
                        let n=m.pivot.side<0 ? 0:1
                        support = support || m.paws[n].anchor != nil
                    }
                    stamp = stamp || m.tap>0.1
                }
                precondition(!m.release.active && stamp==(scene==4))
                if scene==0 {precondition(walked && planted && m.moving<0.001)}
                if scene==1 {precondition(support)}
                if scene==3 {precondition(m.carry.active && m.grip==1)}
                else {precondition(hypot(m.pos.x-m.last.x-46*scale,m.pos.y-m.last.y+37*scale)<0.05)}
            }
        }
        print("Return, pivot, stop, re-grab, short tap and sustained chase",hz,"Hz. Peak press step",peak,"skid degrees",skid)
        precondition(peak<500*dt && skid<37)
    }
}

// Deterministic seeds for clips and tests. Production uses a fresh random seed.
func idleSeed(_ action:IdleAction)->UInt64 {
    for seed in UInt64(1)...512 {
        var life=IdleLife(seed:seed)
        life.step(0.25,idle:0.25,blocked:false)
        life.step(1.75,idle:2,blocked:false)
        if life.action==action {return seed}
    }
    preconditionFailure("No sample for idle action")
}

func idleChecks() {
    let bounds=CGRect(x:0,y:0,width:1440,height:900)
    let centre=pt(750,460)
    for hz in [60,120] {
        let dt=1/F(hz)
        // Run long, uninterrupted pauses. Count actual starts, not frames
        // spent displaying the same choice. A nap must end the sequence.
        var multiple=0
        for seed in 1...80 {
            var life=IdleLife(seed:UInt64(seed)),last=IdleAction.quiet
            var lastStart:F = -1
            for i in 1...hz*90 {
                let t=F(i)*dt
                life.step(dt,idle:t,blocked:false)
                if life.action != .quiet && life.start != lastStart {
                    precondition(life.action != last && last != .yawn)
                    if last == .quiet {precondition(abs(t-2)<0.001)}
                    else {
                        let gap=t-lastStart-last.duration
                        precondition(gap>=4-0.0001 && gap<=7+dt)
                        multiple+=1
                    }
                    last=life.action;lastStart=t
                }
                if life.dozing {precondition(last == .yawn && t>=lastStart+3-0.0001)}
                if t>lastStart+6.6 && last == .yawn {precondition(life.sleepingTime>0)}
            }
        }
        precondition(multiple>80)
        // Avoid a repeat across separate pauses too.
        var life=IdleLife(seed:23),last=IdleAction.quiet
        for _ in 0..<100 {
            for i in 0...3*hz {life.step(dt,idle:F(i)*dt,blocked:false)}
            precondition(life.action != last && life.action != .quiet)
            last=life.action
        }
        var first:F=0,asleep:F=0
        for action in IdleAction.allCases where action != .quiet {
            var m=Motion(),peak:F=0,contacts=0
            m.life=IdleLife(seed:idleSeed(action))
            let target=pt(centre.x+46*0.84,centre.y-37*0.84)
            var strongest=m,previous:F=0
            for i in 1...hz*(action == .yawn ? 10:7) {
                let t=F(i)*dt
                m.pointer(to:centre,dt:dt,size:0.84,bounds:bounds,buttons:0)
                precondition(hypot(m.pos.x-target.x,m.pos.y-target.y)<0.001)
                if i==2*hz {precondition(m.life.action==action && m.sit==1)}
                if action != .yawn {precondition(m.sleep==0)}
                if m.sleep>0 && first==0 {first=t}
                if m.sleep==1 && asleep==0 {asleep=t}
                let pose=IdlePose(m.life)
                if t>=6.25 {precondition(pose.food==0 && pose.paw==0 && pose.jaw==0 && pose.stretch==0)}
                if pose.bite>0.9 && previous<=0.9 {contacts+=1}
                previous=pose.bite
                let level=max(pose.tilt,pose.lick,pose.stretch,pose.jaw,pose.bite)
                if level>peak {strongest=m;peak=level}
            }
            precondition(peak>0.95 && contacts==(action == .snack ? 2:0))
            for button in [0,1,2] {
                var cat=strongest
                for i in 1...hz/2 {
                    let hand=pt(centre.x+F(i)*dt*170,centre.y)
                    cat.pointer(to:hand,dt:dt,size:0.84,bounds:bounds,buttons:button)
                    let pose=IdlePose(cat.life)
                    if i==1 {precondition(cat.pos.x>target.x && cat.life.weight>0.94)}
                    if F(i)*dt>0.16 {
                        precondition(pose.food==0 && pose.bite==0 && pose.lick==0 && pose.jaw==0 && pose.stretch==0 && pose.tilt==0)
                    }
                }
                precondition(cat.sit==0 && cat.sleep==0 && cat.grip==(button==0 ? 0:1))
            }
        }
        precondition(abs(first-5)<0.03 && abs(asleep-8.5)<0.03)
        print("Idle rotation, two bites, interrupt and wake",hz,"Hz. Drowsy and asleep (seconds)",first,asleep)
    }
}

// Bit 2 is the middle button. Replay the normal event entry point and
// require two bites per meal, independent of press length or frame rate.
func middleButtonChecks() {
    let area=CGRect(x:0,y:0,width:1440,height:900),home=pt(630,440)
    for hz in [60,120] {
        let dt=1/F(hz)
        func advance(_ m:inout Motion,_ p:CGPoint,_ button:Int) {
            m.pointer(to:p,dt:dt,size:0.84,bounds:area,buttons:button)
        }
        func cat(_ action:IdleAction,_ seconds:F)->Motion {
            var m=Motion()
            m.life=IdleLife(seed:idleSeed(action))
            for _ in 0..<Int(seconds*F(hz)) {advance(&m,home,0)}
            return m
        }
        func meal(_ m:inout Motion,_ pressFrames:Int) {
            var bites=0,visible:F=0,previous:F=0
            for i in 0..<(hz*7/2) {
                advance(&m,home,i<pressFrames ? 4:0)
                let pose=IdlePose(m.life)
                if pose.food>0.1 && visible==0 {visible=F(i+1)*dt}
                if pose.bite>=0.9 && previous<0.9 {bites+=1}
                previous=pose.bite
                precondition(m.grip==0 && m.tap==0 && !m.release.active)
            }
            precondition(visible>0 && visible<0.64 && bites==2 && m.sit==1 && m.sleep==0)
            precondition(!m.life.eating && IdlePose(m.life).food==0)
        }
        var firstFrame=Motion()
        meal(&firstFrame,1)
        for mode in FollowMode.allCases {
            var m=cat(.tilt,0.1);m.mode=mode
            meal(&m,1)
            meal(&m,4*hz)
            for _ in 0..<hz {advance(&m,home,4);precondition(!m.life.eating)}
            advance(&m,home,0)
            meal(&m,1)
        }
        // Exercise later rounds in the actual renderer, not just the lottery.
        // Seed 89 visits stretch, groom, then nap without any pointer motion.
        var cycle=Motion()
        cycle.life=IdleLife(seed:89)
        var lifted=false,washed=false,yawned=false
        for i in 1...hz*27 {
            advance(&cycle,home,0)
            let pose=IdlePose(cycle.life)
            if i<4*hz && pose.stretch>0.95 {lifted=true}
            if i>8*hz && pose.lick>0.95 {washed=true}
            if i>16*hz && pose.jaw>0.95 {yawned=true}
            if i<19*hz {precondition(cycle.sleep==0)}
        }
        precondition(lifted && washed && yawned && cycle.sleep==1 && cycle.restClock>1)
        meal(&cycle,1)
        var resumed=false
        for _ in 0..<7*hz {
            advance(&cycle,home,0)
            if cycle.life.action != .quiet && cycle.life.action != .snack {resumed=true}
        }
        precondition(resumed)
        var sleeping=cat(.yawn,9.5)
        precondition(sleeping.sleep==1)
        meal(&sleeping,1)
        for action in [IdleAction.groom,.tilt,.stretch,.yawn] {
            var m=cat(action,2.0)
            let until=m.life.start+(action == .yawn ? 2.85:0.62)
            while m.idle<until {advance(&m,home,0)}
            meal(&m,1)
        }
        var rapid=cat(.tilt,1.6)
        var bites=0,previous:F=0
        for i in 0..<4*hz {
            advance(&rapid,home,i<2*hz && i%(hz/6)==0 ? 4:0)
            let bite=IdlePose(rapid.life).bite
            if bite>0.9 && previous<=0.9 {bites+=1}
            previous=bite
        }
        precondition(bites==2)
        var drag=cat(.tilt,0.2)
        for i in 0..<hz {
            advance(&drag,pt(home.x+F(i),home.y),i<hz/2 ? 1:5)
            precondition(!drag.life.eating)
        }
        precondition(drag.carry.active && drag.grip==1)
        // Ambient meals stay interruptible. A deliberate middle click
        // protects the full sequence, including its transition into sitting.
        var spontaneous=cat(.snack,2.8)
        precondition(spontaneous.life.eating && !spontaneous.feeding)
        for i in 1...hz/3 {advance(&spontaneous,pt(home.x+F(i),home.y),0)}
        precondition(!spontaneous.life.eating && IdlePose(spontaneous.life).food==0 && spontaneous.sit==0)
        var leave=cat(.tilt,1.8)
        let goal=pt(1100,662),spot=leave.presented
        var peak:F=0,lips:F=0
        // A notch immediately before the switch closes must not win.
        leave.pointer(to:home,dt:dt,size:0.84,bounds:area,buttons:0,wheel:1)
        for i in 0..<(hz*6) {
            let t=F(i)*dt
            let button=i==0 ? 4:(t>0.25 && t<3.7 ? 1:0)
            leave.pointer(to:goal,dt:dt,size:0.84,bounds:area,buttons:button,wheel:t<3 ? 1:0)
            if t<3.08 {precondition(leave.feeding && hypot(spot.x-leave.pos.x,spot.y-leave.pos.y)<0.01)}
            precondition(!leave.release.tumbling && !leave.carry.active && leave.tap==0)
            peak=max(peak,leave.runBlend);lips=max(lips,IdlePose(leave.life).lips)
        }
        precondition(lips>0.95 && peak>0.9 && !leave.feeding && !leave.release.active)
        precondition(hypot(leave.pos.x-goal.x-46*0.84,leave.pos.y-goal.y+37*0.84)<0.05)
        advance(&leave,goal,1);advance(&leave,goal,0)
        precondition(leave.sinceTap<0.04)
        var crossing=cat(.tilt,1.6)
        let neighbor=area.offsetBy(dx:area.width,dy:0)
        let mouse=pt(1820,526)
        advance(&crossing,home,4)
        for i in 0..<(hz*8) {
            let old=crossing.presented
            crossing.pointer(to:mouse,dt:dt,size:0.84,bounds:neighbor,buttons:0)
            if i<3*hz {precondition(crossing.feeding && crossing.presented==old)}
            precondition(hypot(old.x-crossing.presented.x,old.y-crossing.presented.y)<600*dt)
        }
        precondition(hypot(crossing.pos.x-mouse.x-46*0.84,crossing.pos.y-mouse.y+37*0.84)<0.1)
        print("Meal completed on original display and continuous chase across adjacent screen bounds passed",hz,"Hz")
        var other=cat(.tilt,0.1)
        for _ in 0..<hz {advance(&other,home,8)}
        precondition(!other.life.eating && other.grip==0 && other.tap==0)
        print("Middle button: stand, sleep, bypass, held, repeat, chords, protected meal, pursuit, idle interruption and side button passed",hz,"Hz")
    }
}

// Check the handoffs that are hard to see in a small desktop sprite.
func idlePoseChecks() {
    for hz in [60,120] {
        let dt=1/F(hz)
        for action in [IdleAction.stretch,.groom,.snack] {
            var life=IdleLife(seed:idleSeed(action)),previous=IdlePose(IdleLife(seed:1))
            var licks=0,chews=0,contacts=0
            var wiped=false,planted=false,lag=false
            for i in 1...hz*5 {
                life.step(dt,idle:F(i)*dt,blocked:false)
                guard life.action==action else {continue}
                let pose=IdlePose(life)
                if pose.stretch>0.98 {
                    precondition(pose.reach==1 && pose.farReach==1 && pose.raise>0.97)
                    planted=true
                }
                if pose.reach-pose.farReach>0.2 {lag=true}
                if action == .stretch {precondition(pose.reach+0.0001>=pose.farReach)}
                if pose.wipe>0.95 {precondition(pose.squint>0.9)}
                if pose.earPress>0.95 {precondition(pose.rub>0.79)}
                if pose.lick>0.95 && previous.lick<=0.95 {licks+=1}
                if pose.wipe>0.95 {precondition(licks==2 && pose.paw==1);wiped=true}
                if pose.chew>0.95 && previous.chew<=0.95 {chews+=1}
                if pose.bite>0.95 && previous.bite<=0.95 {
                    contacts+=1
                    precondition(pose.pin==1 && abs(pose.remaining-(contacts==1 ? 1:0.62))<0.001)
                }
                if action == .snack {
                    precondition(pose.remaining<=previous.remaining && pose.remaining>=0)
                    let t=life.time-life.start
                    if t>=1.60 && t<=1.91 {precondition(pose.catchFish==1)}
                    if t>=1.98 {precondition(pose.food==0 && pose.remaining<0.001)}
                    if pose.chew>0.9 && t>2 {precondition(pose.squint<0.3)}
                    if pose.lips>0 {precondition(pose.food==0 && chews==3)}
                }
                previous=pose
            }
            if action == .groom {precondition(wiped && licks==2)}
            if action == .stretch {precondition(planted && lag)}
            if action == .snack {precondition(contacts==2 && chews==3 && previous.food==0)}
        }
        print("Stagger, planted paws, grooming strokes, wipe, bite contacts and chewing passed",hz,"Hz")
    }
}

func wheelChecks() {
    let bounds=CGRect(x:-1440,y:-100,width:1440,height:900)
    let pointer=pt(-760,360)
    for hz in [60,120] {
        let dt=1/F(hz)
        var worst:F=0,peak:F=0
        for size:F in [0.58,0.84,1.18] {
            for dir:F in [-1,1] {
                for scenario in 0...7 {
                    var m=Motion()
                    m.life=IdleLife(seed:idleSeed(.yawn))
                    var p=pointer
                    if scenario==3 {p.x=dir>0 ? bounds.minX+1:bounds.maxX-1}
                    func frame(_ scroll:F=0,_ buttons:Int=0) {
                        m.pointer(to:p,dt:dt,size:size,bounds:bounds,buttons:buttons,wheel:scroll)
                    }
                    for _ in 0..<(scenario==4 ? 9*hz:hz) {frame()}
                    if scenario==4 {precondition(m.sleep==1)}
                    let start=m.pos
                    var firstWay=false,otherWay=false,ran=false
                    var previous:F=0,stop:F=0,lastInput:F=0
                    for i in 0..<(6*hz) {
                        let t=F(i)*dt,old=m.pos
                        var pulse:F=i==0 ? dir:0
                        if scenario==1 && t<1.6 {pulse=dir}
                        if scenario==2 && (0.53..<1.56).contains(t) {pulse = -dir}
                        if scenario==5 && t>0.45 {p=pt(pointer.x+175,pointer.y+110)}
                        if scenario==6 && i==Int(0.92*F(hz)) {pulse=dir}
                        if pulse != 0 {lastInput=t}
                        if scenario==7 {p.x=pointer.x+70*ease((t-0.48)/0.28)}
                        frame(pulse,scenario==7 && t>=0.48 ? 1:0)
                        let r=m.release
                        precondition(r.height==0 && !r.thrown)
                        // A later idle draw can legitimately select a snack.
                        if m.idle+1e-9<IdleLife.firstDraw {
                            precondition(!m.life.eating,"meal in scenario \(scenario) at \(t) idle \(m.idle)")
                        }
                        if r.active && !r.returning && !r.cancelled {
                            let travel=(old.x-m.pos.x)*dir
                            firstWay = firstWay || travel>0.01
                            otherWay = otherWay || travel < -0.01
                            precondition(abs(m.pos.y-start.y)<0.001)
                            precondition(m.pos.x>=bounds.minX+53*size-1e-8 && m.pos.x<=bounds.maxX-53*size+1e-8,
                                         "edge \(scenario) \(m.pos.x) at \(t)")
                            let step=abs(atan2(sin(r.rotation-previous),cos(r.rotation-previous)))
                            peak=max(peak,step)
                            precondition(step<14*dt)
                            previous=r.rotation
                            stop=t
                        }
                        ran = ran || (r.returning && m.runBlend>0.3)
                    }
                    precondition(!m.release.active)
                    if scenario==7 {precondition(m.carry.active && m.grip==1);continue}
                    precondition(stop-lastInput<1.35)
                    if scenario==2 {precondition(firstWay && otherWay)}
                    if scenario==0 || scenario==4 {
                        precondition(firstWay && !otherWay && abs(previous+dir*tau)<0.001)
                    }
                    if scenario==1 {precondition(abs(previous)>=3*tau && ran)}
                    if scenario==6 {precondition(abs(previous+dir*tau)<0.001 && stop<1.3)}
                    if scenario != 3 {
                        let err=hypot(m.pos.x-p.x-46*size,m.pos.y-p.y+37*size)
                        worst=max(worst,err)
                        precondition(err<0.01)
                    }
                }
            }
        }
        var m=Motion()
        for i in 0..<(2*hz) {
            let hand=pt(pointer.x+min(1,F(i)*dt)*80,pointer.y)
            m.pointer(to:hand,dt:dt,size:0.84,bounds:bounds,buttons:i<hz ? 1:0,wheel:1)
            precondition(!m.release.rollingOnFloor)
        }
        print("Floor rolls: up/down, burst, reversal, edges, wake, chase, no queued roll, drag",hz,"Hz. Return error",worst,"Peak radians/frame",peak)
    }
}
