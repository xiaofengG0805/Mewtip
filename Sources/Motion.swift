// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import Foundation
import CoreGraphics
typealias F = CGFloat
let tau = F.pi*2
func unit(_ n:F) -> F { max(0,min(1,n)) }
func ease(_ n:F) -> F { let t=unit(n);return t*t*(3-2*t) }
func mix(_ a:F,_ b:F,_ u:F) -> F { a+(b-a)*u }

// All weights affect the skeleton only. The position spring runs independently.
struct WeightShift {
    private var launchAge:F=1, launchForce:F=0, quiet:F=1
    private var stopAge:F=1, stopForce:F=0, cruise:F=0
    private var rollRate:F=0
    private(set) var planted:F=0, coil:F=0, drive:F=0, brace:F=0, settle:F=0, roll:F=0

    mutating func step(_ dt:F, intent:F, speed:F, pace:F, spin:F, sleep:F) {
        launchAge += dt; stopAge += dt
        if speed<32 && intent<48 {quiet += dt}
        else if speed>95 {quiet=0}
        if intent>135 && quiet>0.13 && launchAge>0.35 {
            launchAge=0; launchForce=0; quiet=0
        }
        if launchAge<0.052 {
            launchForce=max(launchForce,ease((intent-125)/205))
        }
        let awake=1-sleep
        // Overlap the crouch and extension. Never wait for the pose to finish.
        coil=launchForce*ease(launchAge/0.055)*(1-ease((launchAge-0.055)/0.085))*awake
        drive=launchForce*ease((launchAge-0.069)/0.086)*(1-ease((launchAge-0.155)/0.115))*awake*ease(speed/115)

        // A reversal only crosses zero velocity briefly. Require an actual stop.
        if pace>165 && speed>155 {cruise=max(cruise*exp(-dt*4),speed)}
        else {cruise *= exp(-dt*5)}
        if cruise>145 && intent<86 && speed<pace-16 && abs(spin)<6 && stopAge>0.33 {
            stopAge=0; stopForce=ease((cruise-110)/185); cruise=0
        }
        if intent>130 {stopForce *= exp(-dt*18)}
        planted=stopForce*ease(stopAge/0.074)*(1-ease((stopAge-0.26)/0.16))*awake
        brace=stopForce*ease(stopAge/0.085)*(1-ease((stopAge-0.102)/0.158))*awake
        settle=stopForce*ease((stopAge-0.109)/0.096)*(1-ease((stopAge-0.205)/0.195))*awake

        // Signed lateral acceleration, with a soft limit on tight corners.
        let target=tanh(spin*min(speed,460)/1190)*ease((speed-42)/105)*awake
        rollRate += (625*(target-roll)-45*rollRate)*dt
        roll += rollRate*dt
    }
}

enum FollowMode:String,CaseIterable {
    case quick, regular, slow
    var title:String {
        switch self {case .quick:return "闪电猫"; case .regular:return "跟屁猫"; case .slow:return "小笨猫"}
    }
    var hint:String {
        switch self {case .quick:return "响应快"; case .regular:return "标准"; case .slow:return "响应慢"}
    }
    func frequency(grip:F)->F {
        switch self {case .quick:return 82; case .regular:return 23+11*grip; case .slow:return 9.6+6.4*grip}
    }
}

// The paw lifts vertically, then plants before the chest settles. A repeat starts
// from the current position and velocity instead of snapping back to the floor.
struct Strike {
    var age:F=1, reach:F=0, arch:F=0, contact:F=0
    private var velocity:F=0, liftRate:F=0, again:F=0
    mutating func start(_ delay:F) {age = -delay; again=reach}
    private func follow(_ value:F,_ rate:F,_ goal:F,_ hz:F,_ dt:F)->(F,F) {
        let d=value-goal,k=rate+hz*d,e=exp(-hz*dt)
        return (unit(goal+(d+k*dt)*e),(rate-hz*k*dt)*e)
    }
    mutating func step(_ dt:F) {
        age += dt
        let t=max(0,age)
        let extend=ease(t/0.069)
        let retract=1-ease((t-0.16)/0.14)
        let goal=again*(1-extend)+extend*retract
        let lift=ease(t/0.042)*(1-ease((t-0.052)/0.033))
        (reach,velocity)=follow(reach,velocity,goal,100,dt)
        (arch,liftRate)=follow(arch,liftRate,lift,150,dt)
        let hit=ease((t-0.096)/0.013)*(1-ease((t-0.134)/0.102))
        contact += (hit-contact)*(1-exp(-dt*145))
        if age>0.48 {reach=0;arch=0;contact=0;velocity=0;liftRate=0}
    }
}

// Semi-implicit integration at <= 1/240 s. Each link responds to the
// previous one, so the paws keep moving briefly after the neck stops.
struct Swing {
    var value:F=0, rate:F=0
    mutating func step(_ goal:F,_ frequency:F,_ damping:F,_ dt:F) {
        rate += (frequency*frequency*(goal-value)-2*damping*frequency*rate)*dt
        value += rate*dt
    }
}

// Short, overlapping weight transfers superimposed on the normal carry.
// Screen y points down. Holding still after a pickup never restarts the motion.
struct Pickup {
    var load:F=0, pull:F=0, tuck:F=0, hindTuck:F=0, settle:F=0
    var support:F=0, brace:F=0, tailLag:F=0
    init(_ h:Carry) {
        let t=h.pickupAge
        guard t<0.42 else {return}
        // If the user lets go in mid-lift, fade the current pose without
        // advancing to a new one. The ordinary landing is already running.
        let weight:F=h.active ? 1:1-ease(h.releaseAge/min(0.095,max(0.012,t*0.94)))
        guard weight>0 else {return}
        func pulse(_ start:F,_ peak:F,_ end:F)->F {
            weight*ease((t-start)/(peak-start))*(1-ease((t-peak)/(end-peak)))
        }
        load=pulse(0,0.045,0.095)
        pull=pulse(0.036,0.116,0.218)
        tuck=pulse(0.045,0.134,0.232)
        support=weight*ease(t/0.029)*(1-ease((t-0.084)/0.060))
        brace=pulse(0.040,0.089,0.149)
        hindTuck=pulse(0.084,0.166,0.271)
        tailLag=pulse(0.058,0.143,0.259)
        settle=pulse(0.202,0.271,0.355)-0.31*pulse(0.295,0.347,0.420)
    }
    var headY:F {3.15*load-3.9*pull+0.66*settle}
    var chestY:F {3.8*load-6.3*pull+1.4*settle}
    var hipY:F {4.1*load-3.6*brace-6.7*hindTuck+2.15*settle}
    func pawY(_ front:Bool,_ toe:F,_ ground:F,_ grip:F)->F {
        if front {return toe-8.4*tuck+1.8*settle}
        // Counter the centre's eight-point rise while the rear legs support it.
        let planted=mix(toe,ground+8*grip,support)
        return planted-13.2*hindTuck+2.8*settle
    }
}

// Estimate a throw from actual display samples, including button-up.
// Physics substeps share one input, so they must never count as independent
// evidence of a flick. A short deceleration or tiny recoil is normal.
private struct FlickTrace {
    private struct Sample {
        let delta:CGPoint,dt:F,priorSpeed:F
        var length:F {hypot(delta.x,delta.y)}
    }
    private static let launchSpeed:F=1020
    private var recent=[Sample]()
    private var candidate:CGPoint?
    private var pause:F=0, gap:F=0, rollingSpeed:F=0
    private var coast=CGPoint.zero

    mutating func sample(from a:CGPoint,to b:CGPoint,dt:F)->CGPoint? {
        let delta=CGPoint(x:b.x-a.x,y:b.y-a.y)
        let length=hypot(delta.x,delta.y)
        let prior=rollingSpeed
        rollingSpeed += (length/dt-rollingSpeed)*(1-exp(-dt/0.045))
        pause+=dt;gap+=dt
        coast.x+=delta.x;coast.y+=delta.y
        if let v=candidate {
            // A coarse frame can include the final partial report. Only
            // forgive a longer coast if it continues along the throw.
            let drift=hypot(coast.x,coast.y)
            let forward=dt>0.024 && coast.x*v.x+coast.y*v.y>0.9*drift*hypot(v.x,v.y)
            if pause>0.067 || drift>(forward ? 30:13) {candidate=nil}
        }
        // A 120 Hz display may see a 60 Hz mouse twice at the same
        // position. Charge the next movement for both frames.
        if gap>0.050 {recent.removeAll(keepingCapacity:true)}
        guard length>0 else {return candidate}
        let move=Sample(delta:delta,dt:recent.isEmpty ? dt:gap,priorSpeed:prior)
        gap=0
        recent.append(move)
        var x:F=0,y:F=0,path:F=0,span:F=0,fast=0
        var evidence:CGPoint?
        for (index,s) in recent.reversed().enumerated() {
            span+=s.dt
            if span>0.0841 || index>=24 {
                recent.removeFirst(recent.count-index)
                break
            }
            x+=s.delta.x;y+=s.delta.y;path+=s.length
            if s.length>=Self.launchSpeed*s.dt {fast+=1}
            guard fast>=2 else {continue}
            // The first packet after rest has an unknown reporting interval.
            // Bound it using the cadence of the other packets in this stroke.
            let interval=max(span,(span-s.dt)*F(index+1)/F(index))
            let distance=hypot(x,y),speed=distance/interval
            guard interval>=0.026, distance>=43, distance>=path*0.89,
                  speed>=Self.launchSpeed, length>=570*move.dt,
                  x*delta.x+y*delta.y>=0.70*distance*length else {continue}
            // A borderline stroke needs a sustained increase over the hand
            // speed before it began. A crisp flick still works on a short arc.
            if speed<1240 && (speed<1100 || interval<0.051 || speed-s.priorSpeed<240) {continue}
            evidence=CGPoint(x:x/interval,y:y/interval)
        }
        if let velocity=evidence {
            candidate=velocity;pause=0;coast = .zero
        }
        return candidate
    }
}

// A held drag and a tap are mutually exclusive. The ground yaw continues
// beneath the suspended pose, including on turns across the -pi/pi seam.
struct Carry {
    var downAt=CGPoint.zero, duration:F=0, moved=false, active=false
    var amount:F=0, pickupAge:F=1, releaseAge:F=1, strength:F=0
    var velocity=CGPoint.zero, gaze=CGPoint.zero
    var turnOrigin=CGPoint.zero, hand=CGPoint.zero
    var shoulder=Swing(), hip=Swing(), length=Swing(), tail=Swing(), curl=Swing()
    var legs=[Swing](repeating:Swing(),count:4)
    var angle:F {shoulder.value}
    var grip:F {ease(amount)}
    var landing:F {strength*ease((releaseAge-0.115)/0.060)*(1-ease((releaseAge-0.175)/0.15))}
    var rearLanding:F {strength*ease((releaseAge-0.16)/0.065)*(1-ease((releaseAge-0.225)/0.14))}
    var rebound:F {strength*ease((releaseAge-0.22)/0.095)*(1-ease((releaseAge-0.315)/0.15))}
    var flutter:F {tanh(shoulder.rate*0.24)}
    var stretch:F {tanh(length.value*1.22)}
    var speed:F {hypot(velocity.x,velocity.y)}
    mutating func turn(to p:CGPoint,dt:F,from heading:F)->F? {
        // Accumulate actual travel. Stationary input does not continuously
        // re-aim the head from the noisy last few subpixels of a drag.
        let k=1-exp(-dt/0.026)
        hand.x += (p.x-hand.x)*k
        hand.y += (p.y-hand.y)*k
        let dx=hand.x-turnOrigin.x, dy=hand.y-turnOrigin.y
        guard hypot(dx,dy)>4 else {return nil}
        turnOrigin=hand
        let delta=atan2(dx,-dy)-heading
        let change=atan2(sin(delta),cos(delta))
        // Small corrections need sustained travel. A real reversal acts at once.
        let gain=mix(0.25,1,ease((abs(change)-0.18)/0.34))
        return heading+change*gain
    }
    func footGrip(_ front:Bool)->F {
        if active || amount==0 {return grip}
        // Forepaws reach the floor first. Preserve partial pickups on release.
        return front ? ease(amount-releaseAge*2.12):grip
    }
    mutating func step(_ p:CGPoint,_ raw:CGPoint,_ held:Bool,_ dt:F,_ yaw:F) {
        if held {
            if duration==0 {downAt=p}
            duration+=dt
            moved = moved || hypot(p.x-downAt.x,p.y-downAt.y)>=4
            if !active && duration>=0.21 && moved {
                active=true;pickupAge=0;releaseAge=1;turnOrigin=p;hand=p
                curl=Swing(value:tanh(1.9*cos(yaw)-3.3*sin(yaw)))
            }
        } else {
            duration=0;moved=false
            if active {active=false;strength=grip;releaseAge=0}
        }
        if active {pickupAge=min(1,pickupAge+dt)}
        releaseAge+=dt
        amount=unit(amount+dt*(active ? 1/0.18 : -1/0.17))
        guard held || releaseAge<1.2 else {return}

        let alpha=1-exp(-dt/0.032)
        velocity.x += ((held ? raw.x:0)-velocity.x)*alpha
        velocity.y += ((held ? raw.y:0)-velocity.y)*alpha
        let norm=max(72,speed)
        gaze.x += (velocity.x/norm-gaze.x)*(1-exp(-dt*46))
        gaze.y += (velocity.y/norm-gaze.y)*(1-exp(-dt*46))
        let x:F=active ? tanh(velocity.x/610):0
        let y:F=active ? tanh(velocity.y/520):0
        // A change in hand speed excites the pendulum. At constant speed
        // air drag leaves a smaller lean. Gravity brings it back to vertical.
        let push:F=active ? tanh((raw.x-velocity.x)/560):0
        let pull:F=active ? tanh((raw.y-velocity.y)/480):0
        shoulder.step(0.29*x+0.46*push,22,0.56,dt)
        hip.step(0.77*angle+0.21*x+0.29*push,16.5,0.54,dt)
        length.step(0.70*y+0.70*pull,20,0.61,dt)
        for j in 0..<4 {
            let front=j>=2, side:F=j%2==0 ? -1:1
            let parent=front ? angle:hip.value
            let goal=0.62*parent+0.28*x+0.27*push+side*0.12*y
            legs[j].step(goal,(front ? 19:14)+1.35*side,0.56,dt)
        }
        tail.step(0.72*hip.value+0.26*x+0.22*push,11.5,0.60,dt)
        curl.step(tanh(1.9*cos(yaw)-3.3*sin(yaw)),13,0.80,dt)
    }
}

// Express both travel and rotation in turns. A burst keeps the next complete
// turn in reach, never queues a backlog of individual wheel notches.
struct GroundRoll {
    private(set) var phase:F=0, rate:F=0, goal:F=0
    private(set) var finished=false
    let lead:F
    init(_ direction:F, asleep:Bool) {
        lead=asleep ? 0.26:0.17
        push(direction)
    }
    mutating func push(_ direction:F) {
        // Commit to a further turn only near the end of the current one.
        // Changing sign brakes through zero without mirroring the folded cat.
        goal=direction*ceil(direction*phase+0.20)
    }
    mutating func step(_ dt:F)->F {
        let remaining=goal-phase
        let accel:F=16
        let desired=min(2.06,sqrt(2*accel*abs(remaining)))*(remaining<0 ? -1:1)
        rate+=max(-accel*dt,min(accel*dt,desired-rate))
        let previous=phase
        if remaining*rate>=0 && abs(remaining)<=abs(rate*dt)+1e-8 {
            phase=goal;rate=0;finished=true
        } else {phase+=rate*dt}
        return phase-previous
    }
}

// Two adjoining displays share a strip, often only part of an edge.
// The local x coordinate points through the join towards the cursor's screen.
private struct ScreenSeam {
    let home:CGRect, other:CGRect, strip:CGRect
    private let horizontal:Bool, sign:F, edge:F
    init?(_ home:CGRect,_ other:CGRect) {
        let y0=max(home.minY,other.minY), y1=min(home.maxY,other.maxY)
        let x0=max(home.minX,other.minX), x1=min(home.maxX,other.maxX)
        if abs(x1-x0)<0.5 && y1-y0>1 {
            horizontal=true;edge=x0;sign=home.midX>other.midX ? 1:-1
            strip=CGRect(x:min(home.minX,other.minX),y:y0,width:home.width+other.width,height:y1-y0)
        } else if abs(y1-y0)<0.5 && x1-x0>1 {
            horizontal=false;edge=y0;sign=home.midY>other.midY ? 1:-1
            strip=CGRect(x:x0,y:min(home.minY,other.minY),width:x1-x0,height:home.height+other.height)
        } else {return nil}
        self.home=home;self.other=other
    }
    // Find the first adjoining screen on a shortest path. Work in points
    // so mixed Retina and non-Retina displays use the same coordinate space.
    static func firstHop(from source:CGRect,to goal:CGRect,in frames:[CGRect])->ScreenSeam? {
        if let direct=ScreenSeam(goal,source) {return direct}
        guard frames.count>2 else {return nil}
        var queue=[goal],index=0
        while index<queue.count {
            let next=queue[index];index+=1
            if let link=ScreenSeam(next,source) {return link}
            for frame in frames where !queue.contains(frame) && ScreenSeam(next,frame) != nil {
                queue.append(frame)
            }
        }
        return nil
    }
    private func normal(_ p:CGPoint)->F {((horizontal ? p.x:p.y)-edge)*sign}
    private func along(_ p:CGPoint)->F {horizontal ? p.y:p.x}
    private var low:F {horizontal ? strip.minY:strip.minX}
    private var high:F {horizontal ? strip.maxY:strip.maxX}
    private func point(_ n:F,_ t:F)->CGPoint {
        let v=edge+sign*n
        return horizontal ? CGPoint(x:v,y:t):CGPoint(x:t,y:v)
    }
    func guide(from p:CGPoint,to goal:CGPoint,margin:F)->CGPoint {
        let n=normal(p)
        guard n<0 else {return goal}
        // Look ahead to the inside corner. If the straight path misses
        // the overlap, round that corner before turning towards the goal.
        let pad=min(margin+12,(high-low)/2)
        let t=along(p),k=unit((-margin-n)/max(0.1,normal(goal)-n))
        let atCorner=mix(t,along(goal),k)
        if atCorner>=low+pad-1 && atCorner<=high-pad+1 {return goal}
        if n >= -margin && t>=low+margin && t<=high-margin {return goal}
        // Aim through the waypoint. Treating it as a destination would
        // brake the run and stall against the inside edge.
        let turn=max(low+pad,min(high-pad,atCorner))
        let dn=max(0,-margin-n),dt=turn-t
        let reach=hypot(goal.x-p.x,goal.y-p.y)/max(1,hypot(dn,dt))
        return point(n+dn*reach,t+dt*reach)
    }
    // The union of two inset screens and their shared strip is traversable.
    // Clamp to the nearest of those three rectangles, never to the empty
    // notch in the displays' bounding box.
    func constrain(_ p:CGPoint,dx:F,dy:F)->CGPoint {
        func nearest(_ r:CGRect)->CGPoint {
            let x=min(dx,r.width/2),y=min(dy,r.height/2)
            return CGPoint(x:max(r.minX+x,min(r.maxX-x,p.x)),
                           y:max(r.minY+y,min(r.maxY-y,p.y)))
        }
        func d(_ q:CGPoint)->F {hypot(q.x-p.x,q.y-p.y)}
        let a=nearest(home)
        if a==p {return p}
        let b=nearest(other)
        if b==p {return p}
        let c=nearest(strip)
        let side=d(a)<d(b) ? a:b
        return d(c)<d(side) ? c:side
    }
    func throwArea(from p:CGPoint,toward v:CGPoint?,size:F)->CGRect {
        guard let v,abs(normal(p))<720*size,
              strip.insetBy(dx:53*size,dy:53*size).contains(p) else {return home}
        let toward=(horizontal ? v.x:v.y)*sign
        // Widen the flight area only for a throw through the shared edge.
        if normal(p)<0 || toward < -0.5*hypot(v.x,v.y) {return strip}
        return home
    }
}


// Own the ground track from button-up until walking/running back. Coordinates
// here are AppKit screen points (y up). The airborne height is kept separate
// from the ground track so the shadow cannot fly with the cat.
struct Release {
    var active=false, age:F=0
    var origin=CGPoint.zero, contact=CGPoint.zero, end=CGPoint.zero
    var turns=0, sign:F=1, flightTime:F=0, rollTime:F=0, apex:F=0
    private(set) var ceiling:F = .infinity
    var direction=CGPoint.zero
    var cancelled=false, fade:F=1
    private(set) var wheel:GroundRoll?
    var rollingOnFloor:Bool {wheel != nil}
    var tumbling:Bool {thrown || rollingOnFloor}
    private(set) var afterMeal=false
    private var chaseTime:F=1.75
    mutating func keepChasing() {
        // Do not hand a still distant target to the ordinary cursor spring
        // just because the pointer moved to a different screen mid-return.
        chaseTime=max(chaseTime,age-walkAt+0.55)
    }
    var fastReturn:Bool {tumbling || afterMeal}
    // Reuse only the turning, running and braking leg of a return.
    // No drop, landing sound, or turn in the air for a finished meal.
    init(afterMealDistance distance:F) {
        active=true;afterMeal=true;age=walkAt
        chaseTime=max(chaseTime,0.65+distance/560)
    }
    mutating func pushWheel(_ direction:F) {
        wheel?.push(direction)
    }
    init(wheel direction:F, from start:CGPoint, asleep:Bool) {
        wheel=GroundRoll(direction,asleep:asleep)
        active=true;sign=direction
        origin=start;contact=start;end=start
        self.direction=CGPoint(x:direction,y:0)
        rollTime=0.45
    }
    private(set) var deferred:F=0

    // A missed display deadline must not skip a large fraction of a turn.
    // Only the free animation can borrow time. The next input always wins.
    mutating func playback(_ dt:F, cadence:F, held:Bool)->F {
        guard active && tumbling && !held && !cancelled else {deferred=0;return dt}
        let limit=1.35*cadence
        let step=min(limit,dt+min(deferred,0.18*dt))
        deferred=max(0,min(0.080,deferred+dt-step))
        return step
    }
    var thrown:Bool {turns>0}
    var rollEnd:F {flightTime+rollTime}
    var walkAt:F {tumbling ? rollEnd+0.21:0.345}
    var returning:Bool {age>=walkAt}
    // After a long chase, let the selected follow mode take over gradually.
    var rejoin:F {unit((age-walkAt-chaseTime)/0.72)}
    var turnAt:F {tumbling ? rollEnd+0.06:0.198}
    var airborne:F {thrown ? unit(age/flightTime):0}
    var roll:F {thrown ? unit((age-flightTime)/rollTime):0}
    // A half-cubic keeps ground speed and angular velocity proportional.
    private func travel(_ r:F)->F { r*(1.5-0.5*r*r) }
    var progress:F {travel(roll)}
    var unroll:F {age-rollEnd}
    var headFold:F {fold(-0.020,0.155)}
    var foreFold:F {fold(-0.055,0.077)}
    var rearFold:F {fold(0.025,0.200)}
    func fold(_ start:F,_ end:F)->F {
        guard tumbling else {return 0}
        let foldIn:F
        if let wheel {
            let lag=max(0,start)*0.67
            foldIn=ease((age-lag)/(wheel.lead+0.036))
        } else {foldIn=ease((airborne-0.54)/0.46)}
        return fade*foldIn*(1-ease((unroll-start)/(end-start)))
    }
    var brace:F {tumbling ? fade*ease((unroll+0.055)/0.126)*(1-ease((unroll-0.071)/0.168)):0}
    var rotation:F {
        if let wheel {return tau*mix(wheel.phase.rounded(),wheel.phase,fade)}
        guard thrown else {return 0}
        // Start flexing into the roll just before contact. A quadratic
        // ramp joins zero angular velocity to the ground rotation smoothly.
        let t=age-flightTime,w=min(0.054,flightTime*0.23)
        let phase=t<w ? pow(max(0,t+w),2)/(4*w*rollTime):roll
        let angle=sign*tau*F(turns)*travel(phase)
        let nearest=tau*(angle/tau).rounded()
        return mix(nearest,angle,fade)
    }
    var height:F {
        guard thrown else {return 0}
        let f=airborne
        let bounce=3.2*pow(sin(rotation),2)*(1-roll)*ease((age-flightTime)/0.055)
        return (4*apex*f*(1-f)+bounce)*fade
    }
    var extend:F {thrown ? fade*ease(age/0.14)*(1-ease((airborne-0.48)/0.47)):0}
    var tuck:F {fold(0,0.193)}
    var compress:F {
        if let wheel {
            return fade*0.56*ease(age/0.09)*(1-ease((age-wheel.lead)/0.13))
        }
        let t=age-flightTime
        return thrown ? fade*ease((t+0.035)/0.065)*(1-ease((t-0.03)/0.095)):0
    }
    var scriptedPoint:CGPoint {
        func blend(_ a:CGPoint,_ b:CGPoint,_ f:F)->CGPoint {
            CGPoint(x:mix(a.x,b.x,f),y:mix(a.y,b.y,f))
        }
        if rollingOnFloor {return end}
        if !thrown {return blend(origin,contact,ease(age/0.125))}
        if age<flightTime {
            // Match the speed along the floor at touchdown. Leave the
            // parabolic elevation on its own clock so gravity is unchanged.
            let air=hypot(contact.x-origin.x,contact.y-origin.y)
            let ground=hypot(end.x-contact.x,end.y-contact.y)
            let ratio=1.5*ground*flightTime/(rollTime*max(0.01,air))
            let f=airborne
            return blend(origin,contact,f+(1-ratio)*f*f*(1-f))
        }
        return blend(contact,end,progress)
    }

    init() {}
    init(at hand:CGPoint, from start:CGPoint, flick:CGPoint?, size:F, bounds:CGRect) {
        active=true; origin=start
        let inset=bounds.insetBy(dx:53*size,dy:53*size)
        // Line the body up vertically under the release point. Its feet drop
        // from the suspended pose before any movement toward the follow target.
        contact=CGPoint(x:max(inset.minX,min(inset.maxX,hand.x)),
                        y:max(inset.minY,min(inset.maxY,hand.y-44*size)))
        end=contact
        guard let flick else {return}
        let speed=hypot(flick.x,flick.y)
        var dx=flick.x/speed,dy=flick.y/speed
        func room(_ x:F,_ v:F,_ lo:F,_ hi:F)->F {
            abs(v)<0.0001 ? .infinity : ((v>0 ? hi:lo)-x)/v
        }
        // Near the top or bottom, a few points of vertical hand drift
        // must not veto an otherwise safe sideways throw.
        if abs(dy)<0.32 && room(start.y,dy,inset.minY,inset.maxY)<=115*size {
            dx=dx<0 ? -1:1;dy=0
        }
        let available=min(room(start.x,dx,inset.minX,inset.maxX),
                          room(start.y,dy,inset.minY,inset.maxY))/size
        guard available>115 else {return}
        let power=unit((speed-1050)/1350)
        let requested=power>0.72 ? 3:2
        turns=min(requested,available<265 ? 1:available<415 ? 2:3)
        sign=dx<0 ? -1:1
        direction=CGPoint(x:dx,y:dy)
        let travel=min(available,148+128*power+F(turns)*112)
        let ground=min(0.61*travel,F(turns)*(103+12*power))
        let flying=travel-ground
        flightTime=max(0.19,min(0.38,flying/(550+255*power)))
        rollTime=F(turns)*(0.39-0.061*power)
        apex=(45+30*power)*min(1,travel/295)
        func along(_ d:F)->CGPoint {CGPoint(x:start.x+dx*d*size,y:start.y+dy*d*size)}
        contact=along(flying);end=along(travel)
        // The launch screen also owns the bounce, even when the pointer
        // has already moved to a lower screen.
        ceiling=inset.maxY
        // Bound the parabola analytically at the screen ceiling.
        let headroom=max(0,(inset.maxY-start.y)/size)
        let remaining=max(0,(inset.maxY-contact.y)/size)
        apex=min(apex,pow(sqrt(headroom)+sqrt(remaining),2)/4)
    }

    mutating func advance(_ dt:F,held:Bool,target:CGPoint,size:F,yaw:F,
                          position:inout CGPoint,vx:inout F,vy:inout F, bounds:CGRect) {
        // A new press can interrupt a tumble. Uncurl on the spot before
        // the next long press reaches its pickup threshold.
        if held && !returning {cancelled=true}
        if cancelled {
            fade=unit(fade-dt/0.145)
            vx=0;vy=0
            // Keep the current ground point as the start of the next run.
            // A press may still be a tap until the carry threshold is met.
            if fade==0 {cancelled=false;age=walkAt}
            return
        }
        age+=dt
        if var roll=wheel, !roll.finished && !returning {
            let delta=age>roll.lead ? roll.step(min(dt,age-roll.lead)):0
            let inset=bounds.insetBy(dx:53*size,dy:53*size)
            // Limit each displacement, not the phase. A reversal at the
            // display edge must immediately travel back onto the screen.
            end.x=max(inset.minX,min(inset.maxX,end.x+delta*117*size))
            end.y=max(inset.minY,min(inset.maxY,end.y))
            // The feet start to open just before rollEnd. Keep that
            // approach interval when the angular drive stops or reverses.
            rollTime=age+0.070
            wheel=roll
        }
        if !returning {
            position=scriptedPoint;vx=0;vy=0
            return
        }
        let t=max(0,age-walkAt-(afterMeal ? 0.09:0)),dx=target.x-position.x,dy=target.y-position.y
        let d=hypot(dx,dy)/size
        let pace:F=tumbling ? 465:112
        let limit=mix(pace,580,ease((d-72)/160))
        let delta=atan2(dx,-dy)-yaw
        let error=atan2(sin(delta),cos(delta))
        // Pivot on the planted feet before pushing off in the new direction.
        // Let the path lead the torso a little, without running sideways.
        let steer=ease((d-3)/8)
        let aligned=mix(1,ease((cos(error)-0.12)/0.80),steer)
        let course=yaw+max(-0.28,min(0.28,error))
        let arrival=fastReturn ? limit*tanh(10.5*d/limit):min(limit,d*10)
        let speed=arrival*size*ease(t/0.11)*aligned
        let near=speed/max(0.0001,d*size)
        let ax=mix(dx*near,sin(course)*speed,steer)-vx
        let ay=mix(dy*near,-cos(course)*speed,steer)-vy
        let change=hypot(ax,ay)
        let rate:F=aligned<0.4 ? 5100:3600
        let gain=min(1,rate*size*dt/max(0.0001,change))
        vx+=ax*gain;vy+=ay*gain
        position.x+=vx*dt;position.y+=vy*dt
        if d<0.6 && hypot(vx,vy)<8*size && t>0.08 {active=false}
    }
}

// A low-speed turn takes a step around the inside hind foot. The phase
// follows actual yaw travel, so pausing the turn cannot cause foot cycling.
struct Pivot {
    var amount:F=0, angle:F=0, side:F=1
    mutating func step(_ dt:F,spin:F,pace:F,enabled:Bool) {
        let goal:F=enabled ? ease((abs(spin)-3)/4)*(1-ease((pace-55)/235)):0
        if amount<0.01 {angle=0;side=spin<0 ? -1:1}
        amount += (goal-amount)*(1-exp(-dt*(goal>amount ? 36:23)))
        angle += abs(spin)*dt
    }
    func support(_ n:Int)->Bool {n==(side<0 ? 0:1)}
    func stepPose(_ n:Int,_ paw:Paw)->Paw {
        guard amount>0.001 else {return paw}
        let outer=(n%2==0 ? F(-1):1) != side
        let delay:F=n>=2 ? (outer ? 0:0.48):0.24
        let cycle=angle/1.92-delay
        let swing=unit((cycle-floor(cycle))/0.53)
        let arc=support(n) ? 0:pow(sin(F.pi*swing),2)
        let reach:F=outer ? 2.8:-1.8
        return Paw(forward:mix(paw.forward,reach*arc,amount),
                   height:mix(paw.height,(n>=2 ? 6:4)*arc,amount),
                   curl:mix(paw.curl,arc,amount))
    }
}

// Local animation choices only. Draw calls never consume randomness. Timings
// are in seconds, independent of the number of motion substeps or repaints.
enum IdleAction: CaseIterable {
    case quiet, tilt, groom, stretch, yawn, snack
    var duration:F {
        switch self {
        case .quiet:return 0
        case .tilt:return 1.68
        case .groom:return 2.38
        case .stretch:return 2.80
        case .snack:return 2.94
        case .yawn:return .infinity // Sleeping ends on input, never on a timer.
        }
    }
}

struct IdleLife {
    static let firstDraw:F=2, nodOff:F=3, fallAsleep:F=3.5
    private var seed:UInt64
    private var previous:F=0, fadeAge:F=1, interestCooldown:F=0
    private var last:IdleAction = .quiet
    private var nextDraw=IdleLife.firstDraw
    private var feedAt:F?
    var eating:Bool {feedAt != nil || (action == .snack && fadeAge>=0.15)}
    // Only the selected nap has a sleep clock. Later naps start from zero
    // even if the pointer has already been stationary for several minutes.
    var dozing:Bool {
        action == .yawn && fadeAge>=0.15 && time-start>=Self.nodOff
    }
    var sleepingTime:F {
        dozing ? max(0,time-start-Self.nodOff-Self.fallAsleep):0
    }

    // A manual meal bypasses the draw. Fade the old pose and give the
    // forepaws time to settle, then start another normal rest interval.
    mutating func offerSnack(at idle:F,delay:F) {
        if previous>0.18 && fadeAge>=0.15 {fadeAge=0}
        previous=idle
        feedAt=idle+delay
    }
    private(set) var action:IdleAction = .quiet
    private(set) var time:F=0, weight:F=1, alertAge:F=1
    private(set) var interest:F=0, glance:F=0, earSide:F=1, earTime:F=0
    private(set) var blinkTime:F=0, blinkSpan:F=0.2, start:F=0

    init(seed:UInt64 = .random(in:1...UInt64.max)) {self.seed=seed}
    private mutating func draw()->F {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return F(seed >> 40)/16777216
    }
    private mutating func begin(_ choice:IdleAction) {
        action=choice; last=choice; start=time
        if choice == .yawn {nextDraw = .infinity;return}
        let end=time+choice.duration, pause=4+3*draw()
        nextDraw=end+pause
        // Keep the quiet gap alive without drawing another full action.
        blinkTime=end+0.54*pause
        blinkSpan=0.15+0.024*(pause-4)
        earTime=pause>5.5 ? end+1.2:0
    }
    mutating func step(_ dt:F,idle:F,blocked:Bool,facing:F=0,aim:F=0) {
        interestCooldown=max(0,interestCooldown-dt)
        alertAge=min(1,alertAge+dt)
        defer {previous=idle}
        // Freeze the last pose and fade it out even if the pointer stops
        // again immediately. Input and the position spring never have to wait.
        if idle<previous {feedAt=nil;nextDraw=Self.firstDraw}
        if idle<previous && previous>0.18 {
            fadeAge=0
            if previous>0.48 && !blocked {alertAge=0}
        }
        if fadeAge<0.15 {
            fadeAge+=dt
            weight=1-ease(fadeAge/0.15)
            if fadeAge>=0.15 {action = .quiet;interest=0;earTime=0;blinkTime=0}
            return
        }
        time=idle;weight=1
        if previous<0.24 && idle>=0.24 && !blocked {
            if interestCooldown==0 {
                // Pick the shoulder once, even if the next turn crosses ±π.
                // Turn through the front so the face remains visible.
                let front=atan2(sin(facing),cos(facing))
                glance=max(-1.45,min(1.45,0.68*aim-front))
                interest=0.68+0.32*draw()
                interestCooldown=2.8+draw()*2.5
                earSide=draw()<0.5 ? -1:1
                earTime=draw()<0.55 ? 0.45+0.33*draw():0
                blinkTime=draw()<0.5 ? 0.62+0.17*draw():1.56+0.12*draw()
                blinkSpan=0.15+0.095*draw()
            }
        }
        if let due=feedAt {
            if time>=due {feedAt=nil;begin(.snack)}
            return
        }
        if time-start>=action.duration {action = .quiet}
        if time+1e-9>=nextDraw && !blocked {
            // Quiet is the interval between actions, not a lottery entry.
            let choices=IdleAction.allCases.filter{$0 != .quiet && $0 != last}
            let index=Int(draw()*F(choices.count))
            begin(choices[index])
        }
    }
}

// The same envelopes drive the face, shoulder, paw and tail. Keep contact
// beats distinct from the approach and recovery of each joint.
struct IdlePose {
    var look:F=0, tip:F=0, twitch:F=0, blink:F=0, perk:F=0, notice:F=0
    var tilt:F=0, paw:F=0, lick:F=0, bow:F=0, reach:F=0, raise:F=0
    var stretch:F=0, yawn:F=0, jaw:F=0, squint:F=0
    var farReach:F=0, elongate:F=0, plume:F=0, tailSweep:F=0, heave:F=0
    var wipe:F=0, rub:F=0, turnPaw:F=0, sweep:F=0, brush:F=0, earPress:F=0
    var catchFish:F=0, relish:F=0
    var sniff:F=0, secondBite:F=0, pull:F=0, chew:F=0, chomp:F=0, swallow:F=0
    var food:F=0, remaining:F=1, pin:F=0, lean:F=0, bite:F=0, lips:F=0
    init(_ life:IdleLife) {
        func pulse(_ t:F,_ a:F,_ b:F,_ c:F,_ d:F)->F {
            ease((t-a)/(b-a))*(1-ease((t-c)/(d-c)))
        }
        perk=pulse(life.alertAge,0,0.038,0.067,0.19)
        notice=pulse(life.alertAge,0.022,0.077,0.11,0.25)
        let time=life.time, w=life.weight
        guard w>0 else {return}
        look=life.interest*w*pulse(time,0.24,0.51,0.71,1.12)
        tip=life.interest*w*(pulse(time,0.38,0.65,0.68,0.97)-0.34*pulse(time,0.79,1.04,1.07,1.36))
        if life.earTime>0 {
            let t=time-life.earTime
            twitch=w*(pulse(t,0,0.054,0.062,0.16)-0.31*pulse(t,0.10,0.19,0.21,0.32))
        }
        if life.blinkTime>0 {blink=w*pulse((time-life.blinkTime)/life.blinkSpan,0,0.33,0.48,1)}
        let t=time-life.start
        switch life.action {
        case .quiet: break
        case .tilt:
            tilt=w*(pulse(t,0,0.37,0.86,1.38)-0.1*pulse(t,1.18,1.4,1.42,1.68))
            blink=max(blink,w*pulse(t,0.84,0.93,0.97,1.12))
        case .groom:
            // Lift the wrist first. A long stroke, a short one, then wash the cheek.
            paw=w*pulse(t,0.04,0.44,1.94,2.38)
            bow=w*pulse(t,0.18,0.53,1.24,1.65)
            let long=pulse(t,0.43,0.59,0.68,0.89)
            let short=pulse(t,0.96,1.08,1.13,1.30)
            lick=w*(long+short)
            // Tip sweeps back over the pad even while fully extended.
            brush=w*(long*(1-2*ease((t-0.53)/0.27))+short*(1-2*ease((t-1.02)/0.20)))
            turnPaw=w*pulse(t,0.72,0.94,1.22,1.48)
            wipe=w*pulse(t,1.28,1.69,1.73,2.13)
            sweep=w*pulse(t,1.25,1.52,1.61,1.89)
            rub=w*pulse(t,1.47,1.77,1.86,2.22)
            earPress=w*(pulse(t,1.57,1.76,1.79,1.99)-0.17*pulse(t,1.96,2.06,2.07,2.23))
            squint=max(0.52*bow+0.45*lick,w*pulse(t,1.41,1.62,1.95,2.24))
        case .stretch:
            // Set the paws down before loading the shoulders. The toes stay
            // put through the breath and lift separately on the way back.
            // The leading paw is already further forward in projection.
            // It arrives first and retracts last, keeping the wrists apart.
            reach=w*pulse(t,0.05,0.62,2.15,2.66)
            farReach=w*pulse(t,0.15,0.72,2.05,2.54)
            elongate=w*pulse(t,0.10,0.82,2.00,2.56)
            stretch=w*pulse(t,0.32,1.10,1.94,2.43)
            raise=w*pulse(t,0.37,1.03,2.01,2.64)
            plume=w*pulse(t,0.44,1.23,2.10,2.80)
            tailSweep=plume*sin((t-0.82)*4.25)
            heave=stretch*sin((t-0.96)*7.4)
            squint=w*pulse(t,1.11,1.31,1.56,1.89)
        case .snack:
            food=w*pulse(t,0.02,0.21,1.91,1.97)
            sniff=w*pulse(t,0.12,0.40,0.44,0.65)
            pin=w*pulse(t,0.25,0.62,1.65,2.16)
            lean=w*pulse(t,0.07,0.72,1.80,2.29)
            bite=w*(pulse(t,0.70,0.91,0.98,1.23)+pulse(t,1.32,1.54,1.63,1.94))
            // The first bite removes the nose. Lift and draw in the last piece
            // only after the second contact. These clocks also drive the prop.
            remaining=unit(1-0.38*ease((t-0.94)/0.15)-0.62*ease((t-1.71)/0.26))
            secondBite=w*pulse(t,1.16,1.55,1.62,2.05)
            catchFish=w*ease((t-1.48)/0.12)
            pull=w*pulse(t,1.62,1.86,1.91,2.21)
            chomp=w*(pulse(t,0.73,0.85,0.87,0.97)+pulse(t,1.35,1.47,1.51,1.63))
            chew=w*(pulse(t,1.10,1.19,1.20,1.31)+pulse(t,2.00,2.11,2.12,2.23)+pulse(t,2.23,2.32,2.33,2.42))
            swallow=w*pulse(t,2.32,2.49,2.51,2.67)
            lips=w*pulse(t,2.56,2.68,2.72,2.94)
            // Jaw, cheek and lids follow separate beats.
            relish=w*pulse(t,1.78,2.14,2.36,2.64)
            squint=max(0.10*lean+0.81*bite,0.21*relish,0.91*swallow,0.47*lips)
        case .yawn:
            // A heavy blink and nod signal the choice before the long yawn.
            bow=0.52*w*pulse(t,0.10,0.94,1.12,1.88)
            blink=max(blink,w*pulse(t,0.26,0.79,1.02,1.64))
            let t=t-2.15
            yawn=w*pulse(t,0,0.65,0.96,1.60)
            jaw=w*pulse(t,0.24,0.75,0.90,1.37)
            // Let the sleepy eyelids take over gradually after the jaw closes.
            squint=w*pulse(t,0.11,0.56,2.35,2.95)*(1-0.54*ease((t-1.12)/0.65))
        }
    }
}

struct Motion {
    var life=IdleLife()
    var pivot=Pivot()
    var release=Release()
    private var framePeriod:F=1/120
    private(set) var playbackStep:F=0
    var weight=WeightShift()
    var pos = CGPoint.zero, last = CGPoint.zero, ready = false
    var yaw:F = -0.785, heading:F = -0.785, neck:F=0, spin:F=0, turnSign:F=1
    var speed:F=0
    var facing:F {sin(yaw+neck)}
    var drift:F {sin(yaw)}
    var lift:F {cos(yaw+neck)}
    var paws=[Footprint](repeating:Footprint(),count:4)
    var tail=Tail()
    var depth:F {0.40}
    func ground(_ along:F, _ across:F)->CGPoint {
        CGPoint(x:along*drift+across*cos(yaw),y:depth*(along*cos(yaw)-across*drift))
    }
    var clock:F = 0, idle:F = 0, beat:F = 0, sinceTap:F = 100
    var side:F = -1, sleep:F = 0, sit:F=0, restClock:F=0
    var carry=Carry(), buttons=0, presented=CGPoint.zero
    private var flickTrace=FlickTrace()
    // Live desktop geometry is refreshed by AppKit when displays change.
    // Simulations can also supply just consecutive pointer screen frames.
    var displays=[CGRect]()
    private var lastScreen:CGRect?
    private var seam:ScreenSeam?
    private var entrySeam:ScreenSeam?
    private var mealScreen:CGRect?
    var feeding:Bool {mealScreen != nil}
    private var ignoredButtons=0
    private var pressPoint=CGPoint.zero
    private var draggedWithoutPickup=false
    var grip:F {carry.grip}
    var restOrigin=CGPoint.zero, wakeAge:F=1, wakePower:F=0
    var waking:F {wakePower*ease(wakeAge/0.15)*(1-ease((wakeAge-0.15)/0.25))}
    var mode:FollowMode = .regular
    var napSide:F = -1, napLook:F = -0.31, eyelids:F=0
    var steerOrigin=CGPoint.zero, neckRate:F=0
    var walkWeight:F=0, sprintWeight:F=0, cornerHold:F=0
    var intent=CGPoint.zero, glance:F=0, brake:F=0, bank:F=0
    var walkPhase:F=0, runPhase:F=0, walkSpan:F=32, runSpan:F=68
    var compression:F=1, urgency:F=0
    var vx:F=0, vy:F=0, opacity:F=1
    var traveling=false, galloping=false
    var moving:F=0, runBlend:F=0, stride:F=32, filteredSpeed:F=0
    var left=Strike(),right=Strike()
    var tap:F {max(left.reach,right.reach)}
    func strike(_ side:F)->Strike {side<0 ? left:right}

    // Quiet poses breathe slowly. A click, movement or an action returns
    // immediately to normal cadence, including the first wake-up frame.
    var quietRate:Int {
        guard ready,buttons==0,grip==0,!carry.active,!release.active,
              !feeding,sinceTap>0.45 else {return 0}
        if restClock>0.30 {return 15}
        guard idle>1.7,sit==1,life.action == .quiet,moving<0.01 else {return 0}
        return 30
    }

    func canWait(dt:F,mouse:CGPoint,buttons input:Int,wheel:F)->Bool {
        let rate=quietRate
        return rate>0 && dt>0 && dt < 1/F(rate)-0.001 && mouse==last && input==0 && wheel==0
    }

    mutating func click(right:Bool) {
        side = right ? 1 : -1
        let delay=0.13*sleep+0.018*sit
        if right { self.right.start(delay) } else {left.start(delay)}
        sinceTap=0; idle=0
    }

    // The desktop keeps receiving actual mouse events. Only this cat's
    // simulated pointer waits, from the sit-down through the last lip lick.
    mutating func pointer(to p:CGPoint,dt:F,size:F,bounds:CGRect,buttons physical:Int,wheel:F=0,
                          tapEnabled:Bool=true,liftEnabled:Bool=true) {
        ignoredButtons &= physical
        let next=physical & ~ignoredButtons
        let pressed=next & 3 != 0
        if pressed && buttons & 3 == 0 {
            pressPoint=p;draggedWithoutPickup=false
        }
        // Selecting text or moving a window must not become a paw tap
        // on button-up when pickups have been disabled.
        if !liftEnabled && (pressed || buttons & 3 != 0) && hypot(p.x-pressPoint.x,p.y-pressPoint.y)>=4 {
            draggedWithoutPickup=true
        }
        let held=pressed && liftEnabled
        let middleDown=next & 4 != 0 && buttons & 4 == 0
        // A wheel notch often arrives a frame before the middle-button click.
        let freshNotch=release.rollingOnFloor && release.age<0.085
        if middleDown && !feeding && physical & 3 == 0 && buttons & 3 == 0 &&
           !carry.active && grip==0 && (!release.active || freshNotch || release.returning) {
            // While crossing a seam the pointer may already be on the next
            // screen. Keep the meal at the cat's feet until the last bite.
            mealScreen = ready ? (displays.first{$0.contains(pos)} ?? bounds) : bounds
            release=Release()
            vx=0;vy=0;intent = .zero
            if !life.eating {
                idle=1
                life.offerSnack(at:idle,delay:max(0.18,0.50*(1-sit),0.30*sleep))
            }
        }
        if let table=mealScreen {
            // A down inside the animation cannot turn into a tap, pickup or
            // second meal on the first unprotected frame. Wait for its up.
            ignoredButtons=physical;buttons=0
            let anchor=ready && table.contains(pos) ? last:p
            step(to:anchor,dt:dt,size:size,bounds:table,held:false)
            if !life.eating {
                mealScreen=nil
                last=p;steerOrigin=p;restOrigin=p
                let goal=followPoint(p,size,bounds)
                let d=hypot(goal.x-pos.x,goal.y-pos.y)/size
                if d>3 {release=Release(afterMealDistance:d)}
            }
            return
        }
        let released=buttons & ~next
        if tapEnabled && !draggedWithoutPickup && !carry.active && grip<0.1 && (!release.active || release.returning) {
            if released & 1 != 0 {click(right:false)}
            if released & 2 != 0 {click(right:true)}
        }
        // Wheel input steers the current roll until its last turn finishes.
        // Never queue a notch during recovery or a run back to the pointer.
        if wheel != 0 && ready && bounds.contains(pos) && physical==0 && buttons==0 &&
           !carry.active && grip==0 {
            let direction:F=wheel>0 ? -1:1
            if !release.active {
                release=Release(wheel:direction,from:pos,asleep:sleep>0.15)
                vx=0;vy=0
            } else if !release.returning && !release.cancelled && release.wheel?.finished==false {
                release.pushWheel(direction)
            }
        }
        buttons=next
        step(to:p,dt:dt,size:size,bounds:bounds,held:held)
    }

    mutating func configureDisplays(_ frames:[CGRect],mouse:CGPoint,size:F) {
        guard !frames.isEmpty,displays != frames else {return}
        let lostScreen=displays.contains{!frames.contains($0)}
        displays=frames;seam=nil;entrySeam=nil
        guard ready,lostScreen else {return}
        let screen=frames.first{$0.contains(mouse)} ?? frames[0]
        // An old target may be on a disconnected display or in a previous
        // coordinate system. Preserve a protected meal, never a stale toss.
        let keepMeal=feeding
        ignoredButtons |= buttons
        buttons=0;release=Release();carry=Carry();flickTrace=FlickTrace()
        let anchor=followPoint(mouse,size,screen)
        pos=anchor;presented=anchor;last=mouse;lastScreen=screen
        steerOrigin=mouse;restOrigin=mouse;vx=0;vy=0;intent = .zero
        pivot=Pivot();weight=WeightShift()
        paws=Array(repeating:Footprint(),count:4)
        if keepMeal {mealScreen=screen}
    }

    // Analytic critically damped spring, independent of refresh rate.
    private func spring(_ offset:F,_ velocity:F,_ w:F,_ dt:F) -> (F,F) {
        let j=velocity+w*offset, e=exp(-w*dt)
        return ((offset+j*dt)*e,(velocity-j*w*dt)*e)
    }
    mutating func step(to p:CGPoint, dt:F, size:F, bounds:CGRect, held:Bool) {
        // Interpolate the input, not the rendered sprite. Dynamics always take small steps.
        let sampleTime=max(0.0001,min(0.08,dt))
        let engaged=held || carry.active || grip>0 || release.active
        // Keep the previous crossing open until fully on the middle
        // display. Its entry edge is still usable while steering to the exit.
        if let old=seam,old.home.contains(pos),!old.home.insetBy(dx:53*size,dy:53*size).contains(pos) {
            entrySeam=old
        } else if let crossing=entrySeam,
                  !crossing.home.contains(pos) || crossing.home.insetBy(dx:53*size,dy:53*size).contains(pos) {
            entrySeam=nil
        }
        if ready && !bounds.contains(pos),
           let source=displays.first(where:{$0.contains(pos)}) {
            seam=ScreenSeam.firstHop(from:source,to:bounds,in:displays)
        } else if ready && engaged {
            if displays.isEmpty {
                let other=lastScreen.flatMap{$0==bounds ? nil:$0} ?? (seam?.home==bounds ? seam?.other:nil)
                seam=other.flatMap{ScreenSeam(bounds,$0)}
            } else {
                func distance(_ r:CGRect)->F {
                    hypot(max(0,r.minX-p.x,p.x-r.maxX),max(0,r.minY-p.y,p.y-r.maxY))
                }
                seam=displays.compactMap{ScreenSeam(bounds,$0)}.min{distance($0.other)<distance($1.other)}
            }
        } else {seam=nil}
        lastScreen=bounds
        if !ready || (!bounds.contains(pos) && seam?.other.contains(pos) != true) {
            if ready {carry=Carry()}
            release=Release();pivot=Pivot();flickTrace=FlickTrace()
            last=p; steerOrigin=p; restOrigin=p; ready=false; weight=WeightShift()
            vx=0;vy=0;intent = .zero
            // The first input on a new display may itself be a meal.
            if !feeding {idle=0}
            paws=Array(repeating:Footprint(),count:4)
        }
        let from=last
        let raw=CGPoint(x:(p.x-from.x)/sampleTime,y:(p.y-from.y)/sampleTime)
        // Keep an independent hand trace only while lifting. Start on the
        // first movement after a long hold, even before the lift settles.
        let tracking=carry.active || (held && carry.duration+sampleTime>=0.21)
        let flick=tracking ? flickTrace.sample(from:from,to:p,dt:sampleTime):nil
        if !held && carry.duration>0 {flickTrace=FlickTrace()}
        // Capture button-up once, before interpolating this frame. Later
        // cursor movement can steer the return, never the landing point.
        if ready && carry.active && !held && grip>0.20 {
            let launch=carry.pickupAge>=0.055 ? flick:nil
            let arena=seam?.throwArea(from:presented,toward:launch,size:size) ?? bounds
            release=Release(at:p,from:presented,flick:launch,size:size,bounds:arena)
            pos=presented;vx=0;vy=0;intent = .zero
            weight=WeightShift();brake=0;cornerHold=0
            paws=Array(repeating:Footprint(),count:4)
            moving=0;walkWeight=0;runBlend=0;sprintWeight=0;filteredSpeed=0
            traveling=false;galloping=false
        }
        // Estimate refresh independently of occasional long callbacks.
        // A sustained change of display rate converges to the new period.
        let dt=release.playback(sampleTime,cadence:framePeriod,held:held)
        framePeriod += (min(sampleTime,framePeriod*2)-framePeriod)*0.16
        framePeriod=max(1/240,min(1/15,framePeriod))
        playbackStep=dt
        let count=Int(ceil(dt*240))
        // Keep input responsive through the yawn. Filter hand tremor only
        // once she is lying down, preserving the five-point sleep threshold.
        let resting=sleep>0.30 && life.dozing
        let motion=resting ? hypot(p.x-restOrigin.x,p.y-restOrigin.y)>5 : hypot(raw.x,raw.y)>2.0
        let awake=motion || held
        for i in 1...count {
            let u=F(i)/F(count)
            let sample=CGPoint(x:mix(from.x,p.x,u),y:mix(from.y,p.y,u))
            advance(sample,raw,awake,dt/F(count),size,bounds,held)
        }
        last=p
    }

    private func followPoint(_ p:CGPoint,_ size:F,_ bounds:CGRect)->CGPoint {
        // A smooth lateral handover with a nonnegative position derivative.
        let edgeX=ease((bounds.maxX-p.x-45*size)/(154*size))
        let edgeY=ease((p.y-bounds.minY-48*size)/(132*size))
        let margin=53*size
        return CGPoint(
            x:max(bounds.minX+margin,min(bounds.maxX-margin,p.x+(92*edgeX-46)*size)),
            y:max(bounds.minY+margin,min(bounds.maxY-margin,p.y+(37-74*edgeY)*size)))
    }

    private mutating func advance(_ p:CGPoint,_ raw:CGPoint,_ awake:Bool,_ dt:F,
                                  _ size:F,_ bounds:CGRect,_ held:Bool) {
        clock += dt; sinceTap += dt
        if (awake || idle==0) && sleep>0.03 && wakeAge>0.5 {
            wakePower=sleep;wakeAge=0
        }
        wakeAge+=dt
        carry.step(p,raw,held,dt,yaw)
        if release.active && release.thrown {carry.strength=0}
        idle = awake || release.active ? 0 : idle+dt
        life.step(dt,idle:idle,blocked:release.active || held || grip>0 || sinceTap<0.32,
                  facing:yaw+neck,aim:unit((p.x-pos.x)/44+0.5)*2-1)
        let margin=53*size
        let next=seam?.home ?? bounds
        var target=feeding && ready ? pos:followPoint(p,size,next)
        if release.active && release.returning && (next != bounds || hypot(pos.x-target.x,pos.y-target.y)>70*size) {
            release.keepChasing()
        }
        if !feeding,let seam {target=seam.guide(from:pos,to:target,margin:margin)}
        if !ready {pos=target;ready=true}
        if sleep<=0.30 || !life.dozing {restOrigin=p}
        if idle>1 && sit==0 {
            napSide=drift>0.06 ? 1:-1
            let delta=0.52*napSide-yaw-neck
            napLook=yaw+neck+atan2(sin(delta),cos(delta))
        }
        sit=unit(sit+dt*(idle>1 ? 1/0.48 : -1/0.215))
        sleep=unit(sleep+dt*(life.dozing ? 1/IdleLife.fallAsleep : -1/0.245))
        restClock=life.sleepingTime
        let close=life.dozing ? ease((sleep-0.16)/0.62):0
        eyelids += (close-eyelids)*(1-exp(-dt*(close>eyelids ? 18:44)))
        left.step(dt);right.step(dt)
        var w=mode.frequency(grip:grip)
        // Blend the visible pickup from the current stride. Wait until the
        // grip fully owns the pose before parking the hidden spring.
        if release.active && carry.active && grip==1 {
            release=Release();pos=target;vx=0;vy=0
        }
        let old=pos
        if release.active && release.rejoin==0 {
            let floor=seam.flatMap{$0.other.contains(pos) ? $0.other:nil} ?? bounds
            release.advance(dt,held:held,target:target,size:size,yaw:yaw,position:&pos,vx:&vx,vy:&vy,bounds:floor)
        } else {
            if release.active {
                // Reuse the current velocity, starting with a soft spring.
                // This avoids the abrupt timeout when the cursor keeps moving.
                release.age+=dt
                let distance=hypot(pos.x-target.x,pos.y-target.y)/size
                let base=mix(9.6,3,ease((distance-55)/460))
                w=base*pow(w/base,ease(release.rejoin))
                if release.rejoin==1 {release.active=false}
            }
            let (ex,sx)=spring(pos.x-target.x,vx,w,dt)
            let (ey,sy)=spring(pos.y-target.y,vy,w,dt)
            pos.x=target.x+ex; pos.y=target.y+ey; vx=sx;vy=sy
        }
        if (release.active && release.returning) || (!release.active && seam != nil && !feeding) {
            var safe=seam?.constrain(pos,dx:margin,dy:margin) ??
                CGPoint(x:max(bounds.minX+margin,min(bounds.maxX-margin,pos.x)),
                        y:max(bounds.minY+margin,min(bounds.maxY-margin,pos.y)))
            if safe != pos,let entrySeam {
                let enter=entrySeam.constrain(pos,dx:margin,dy:margin)
                if hypot(enter.x-pos.x,enter.y-pos.y)<hypot(safe.x-pos.x,safe.y-pos.y) {safe=enter}
            }
            if safe.x != pos.x {vx=0}
            if safe.y != pos.y {vy=0}
            pos=safe
        }
        // A suspended tail needs a wider margin at outside edges. An
        // interior seam should not push the cat to the other side in one frame.
        let edgeRoom=69*size
        let hand=CGPoint(x:p.x-9*size,y:p.y-29*size)
        let anchor=seam?.constrain(hand,dx:edgeRoom,dy:55*size) ??
            CGPoint(x:max(bounds.minX+edgeRoom,min(bounds.maxX-edgeRoom,hand.x)),
                    y:max(bounds.minY+55*size,min(bounds.maxY-margin,hand.y)))
        if release.active && !release.returning {
            presented=CGPoint(x:pos.x,y:min(release.ceiling,pos.y+size*release.height))
        } else {
            presented=CGPoint(x:mix(pos.x,anchor.x,grip),y:mix(pos.y,anchor.y,grip))
        }
        let distance=hypot(pos.x-p.x,pos.y-p.y)/size
        let desired:F=feeding || release.active ? 1:mix(0.24,1,max(grip,ease((distance-13)/28)))
        opacity += (desired-opacity)*(1-exp(-dt*(desired<opacity ? 36:12)))

        // Input velocity leads the head. Body velocity determines foot placement.
        // In slow mode the cat should still face its path during an abrupt reversal.
        let alpha=1-exp(-dt/(mode == .slow ? 0.095:0.024))
        intent.x += (raw.x-intent.x)*alpha;intent.y += (raw.y-intent.y)*alpha
        if release.active {
            intent=CGPoint(x:vx,y:vy)
            steerOrigin=p
            if release.age>release.turnAt && !carry.active {
                let x=target.x-pos.x,y=target.y-pos.y
                if hypot(x,y)>3*size {heading=atan2(x,-y)}
            } else if release.rollingOnFloor && !carry.active {
                heading=release.sign*F.pi/2
            } else if release.thrown && !carry.active {
                heading=atan2(release.end.x-release.origin.x,release.origin.y-release.end.y)
            }
        }
        let intentSpeed=hypot(intent.x,intent.y)
        let v=hypot(vx,vy)
        // A small displacement can guide the eyes without reversing the whole cat.
        if idle>0.14 {steerOrigin=p}
        if carry.active,let target=carry.turn(to:p,dt:dt,from:heading) {heading=target}
        let dx=p.x-steerOrigin.x,dy=p.y-steerOrigin.y
        let radius:F=3.0, span=hypot(dx,dy)
        if span>radius {
            steerOrigin=CGPoint(x:p.x-dx*radius/span,y:p.y-dy*radius/span)
            if !carry.active && awake && intentSpeed>12 && intent.x*dx+intent.y*dy>0 {
                heading=atan2(intent.x,-intent.y/depth)
            }
        }
        var delta=atan2(sin(heading-yaw),cos(heading-yaw))
        if abs(delta)>2.73 {
            if abs(spin)<0.55 {turnSign=sin(yaw)>0 ? -1:1}
            if delta*turnSign<0 {delta += turnSign*tau}
        } else if abs(delta)>0.23 {turnSign=delta>0 ? 1:-1}
        let airborne=carry.grip
        let steering=mix(410*delta-40*spin,256*delta-31*spin,airborne)
        let acceleration=max(-525,min(525,steering))
        let recovering=release.active && release.age>release.turnAt
        let spinLimit:F=recovering ? 8.3:14
        spin=max(-spinLimit,min(spinLimit,spin+acceleration*dt))
        if abs(delta)>1.55 && intentSpeed>175 {cornerHold=0.11}
        else {cornerHold=max(0,cornerHold-dt)}
        yaw += spin*dt
        let resting=ease((idle-0.24)/0.32)
        let pointerSide=tanh((p.x-pos.x)/(26*size))
        let look=resting*(-0.32*sin(yaw)+0.17*pointerSide*cos(yaw))*(1-sleep)
        // Lead with the eyes and head, easing the lead as the torso catches up.
        let anticipation:F=recovering ? 0.38:0.74
        let neckTarget=mix(anticipation*tanh(delta*1.55),0.80*tanh(delta*1.05),airborne)+look
        let (_,rate)=spring(neck-neckTarget,neckRate,42,dt)
        let headLimit:F=recovering ? 9.1:21.5
        neckRate=max(-headLimit-spin,min(headLimit-spin,rate))
        neck += neckRate*dt
        let tinyLook=(1-moving)*dx/8
        glance += (tanh(2*delta+pointerSide*resting*0.82+tinyLook)-glance)*(1-exp(-dt*39))
        bank += (tanh(spin/9)-bank)*(1-exp(-dt*17))
        brake += (unit((filteredSpeed-v)/120)-brake)*(1-exp(-dt*21))
        // Finish the gallop before the last walking stride. Predict the stop
        // while the forepaws still have time to take the weight.
        let homing=release.active && release.returning && release.fastReturn && release.rejoin==0
        let remaining=hypot(target.x-pos.x,target.y-pos.y)/size
        let arriving=homing && remaining < (galloping ? 44:55)
        let scale:F=homing ? size:1
        let wish=arriving ? intentSpeed*ease((remaining-11)/14):intentSpeed
        weight.step(dt,intent:wish/scale,speed:v/scale,pace:filteredSpeed/scale,spin:spin,sleep:sleep)
        let groundTravel:F=release.active && !release.returning ? 0:hypot(pos.x-old.x,pos.y-old.y)/size
        pivot.step(dt,spin:spin,pace:v/size,enabled:homing && !carry.active)
        updateGait(v,groundTravel,dt,arriving)
        tail.advance(yaw:yaw,spin:spin,phase:beat,clock:clock,walk:moving,
                     run:runBlend,rest:sleep,pace:speed,dt:dt,weight:weight)
        for n in 0..<4 {
            let paw=Paw.sample(n,self)
            let target=footBase(n,paw)
            let world=CGPoint(x:pos.x+target.x*size,y:pos.y-target.y*size)
            let support=pivot.amount>0.6 && pivot.support(n)
            let straight=moving>0.8 && abs(spin)<5 && abs(weight.roll)<0.28
            let lock=grip<0.01 && paw.height<0.36 && (straight || support) &&
                sleep<0.01 && (n<2 || max(tap,grip)<0.01) && urgency<0.995
            paws[n].update(world,lock,dt,size)
        }
    }

    // Preserve C's staggered stance. Project the actual step in screen space.
    func footBase(_ n:Int,_ paw:Paw)->CGPoint {
        let fore=n>=2, side:F=n%2==0 ? -1:1
        let far=unit(side*drift*1.5)
        let diag=4*drift*drift*cos(yaw)*cos(yaw)
        let tuck=max(0,side*drift)*(fore ? -2.85:1.2)
        let stagger=tuck+diag*(fore ? 1.5*far : -1.85-7.9*far)
        let widen=abs(bank)*moving*(fore ? 2.1:1.25)
        let base=ground((fore ? 12.8:-12.15)+stagger*(1-0.93*moving),side*((fore ? 6.85:6.2)+widen))
        let dx=drift,dy=depth*cos(yaw)
        let r=hypot(dx,dy)/(1-0.46*abs(bank))
        // In a tight curve project the stride towards the viewer at the same
        // depth as the torso. Avoid lengthening a leg as its paw comes forward.
        let curve=ease(abs(weight.roll)/0.46)
        let depthScale=mix(1,depth,curve)
        return CGPoint(x:base.x+paw.forward*dx/r,y:base.y+paw.forward*dy/r*depthScale)
    }

    private mutating func updateGait(_ velocity:F,_ travel:F,_ dt:F,_ arriving:Bool) {
        filteredSpeed += (velocity-filteredSpeed)*(1-exp(-dt/0.047))
        traveling = filteredSpeed > (arriving ? 46:(traveling ? 8:18))
        let nextRun = !arriving && (filteredSpeed > (galloping ? 123:175) || (galloping && cornerHold>0))
        if galloping != nextRun {
            // Enter the new cycle where the four paws most closely match the current pose.
            let feet=(0..<4).map {Paw.sample($0,self)}
            var best:F=0, cost=F.infinity
            for sample in 0..<32 {
                let phase=F(sample)/32
                var score:F=0
                for i in 0..<4 {
                    let choice=Paw.pose(i,phase,nextRun,nextRun ? runSpan:walkSpan,compression)
                    let x=choice.forward-feet[i].forward,y=choice.height-feet[i].height
                    score += x*x+2*y*y
                }
                if score<cost {cost=score;best=phase}
            }
            if nextRun && runBlend<0.06 {runPhase=best}
            if !nextRun && runBlend>0.94 {walkPhase=best}
            galloping=nextRun
        }
        walkWeight += ((traveling ? 1:0)-walkWeight)*(1-exp(-dt/0.077))
        sprintWeight += ((galloping ? 1:0)-sprintWeight)*(1-exp(-dt/0.089))
        moving=ease(walkWeight)
        runBlend=ease(sprintWeight)
        speed=unit(filteredSpeed/510)
        let depthFactor=0.73+0.27*drift*drift
        walkSpan=(33+15*ease((filteredSpeed-38)/105))*depthFactor
        runSpan=(68+30*ease((filteredSpeed-130)/250))*depthFactor
        // Compress contact during fast dashes so the paws do not reach past the body.
        let scale=max(0.1,travel/dt)
        let required=scale/(4.6*runSpan)
        compression += (max(0.51,min(1,1/required))-compression)*(1-exp(-dt*39))
        urgency += (ease((required-1.25)/1.90)-urgency)*(1-exp(-dt*22))
        walkPhase += min(travel/walkSpan,3.8*dt)
        runPhase += min(travel/runSpan,4.6*dt)
        // Keep the trunk oscillator continuous while a new contact pattern blends in.
        stride=mix(walkSpan,runSpan,runBlend)
        beat += tau*min(travel/stride,mix(3.8,4.6,runBlend)*dt)
    }
}

struct Paw {
    var forward:F, height:F, curl:F
    static func pose(_ n:Int,_ phase:F,_ running:Bool,_ span:F,_ compression:F)->Paw {
        let timing:F = running ? [0.0,0.08,0.51,0.43][n]:[0,0.5,0.25,0.75][n]
        let t=phase-timing-floor(phase-timing)
        let contact:F = running ? 0.27*compression:0.62
        let u=unit((t-contact)/(1-contact))
        let arc=sin(F.pi*u)
        // Keep stance linear, then roll the paw over the top of the swing.
        let reach=span*(running ? 1/max(0.51,compression):1)
        let swing=reach*(contact*0.5-t+ease(u))
        let limit:F=running ? 15:14
        let travel:F
        if abs(swing)>limit {
            travel=(swing<0 ? -1:1)*(limit+3*tanh((abs(swing)-limit)/3))
        } else {travel=swing}
        let height:F=running ? (n<2 ? 11.5:12.4):(n<2 ? 7:8)
        return Paw(forward:travel,height:height*arc*arc,curl:arc*arc)
    }
    static func sample(_ n:Int,_ m:Motion)->Paw {
        let walk=pose(n,m.walkPhase,false,m.walkSpan,1)
        let run=pose(n,m.runPhase,true,m.runSpan,m.compression)
        let w=m.runBlend
        let active=m.moving*(1-m.sleep)
        let fore=n>=2
        let shift=m.weight
        let plant=fore ? shift.planted : shift.settle
        let reach=mix(walk.forward,run.forward,w)*active
        let launch=(fore ? 2.5:-3.1)*shift.drive
        let along=mix(reach,fore ? 6.0*shift.brace:2.6,plant)+launch
        let swing=active*(1-plant)*(1-0.64*shift.coil)
        let paw=Paw(forward:along,
                   height:mix(walk.height,run.height,w)*swing*(1-0.35*abs(m.bank)),
                   curl:mix(walk.curl,run.curl,w)*swing)
        return m.pivot.stepPose(n,paw)
    }
}

struct Footprint {
    var anchor:CGPoint?
    var offset=CGPoint.zero
    mutating func update(_ world:CGPoint,_ down:Bool,_ dt:F,_ size:F) {
        if down {
            if let p=anchor {
                let dx=(p.x-world.x)/size, dy=(world.y-p.y)/size
                let limit=max(1,hypot(dx,dy)/5.5)
                offset=CGPoint(x:dx/limit,y:dy/limit)
            } else {
                anchor=CGPoint(x:world.x+offset.x*size,y:world.y-offset.y*size)
            }
        } else {
            anchor=nil
            offset.x *= exp(-dt*33);offset.y *= exp(-dt*33)
        }
    }
}

// Directions in a local horizontal plane plus elevation. Each link has fixed
// length, so a reversal can bend the tail without stretching the tip.
struct Tail {
    struct Joint {
        var yaw:F=0, pitch:F=0, yawRate:F=0, pitchRate:F=0
    }
    var curlSide:F=1, curlRate:F=0
    var chain=[Joint](repeating:Joint(),count:14)
    var ready=false, turn:F=0, gallop:F=0, carriage:F=0, restBlend:F=0
    mutating func advance(yaw:F,spin:F,phase:F,clock:F,walk:F,run:F,rest:F,pace:F,dt:F,weight:WeightShift=WeightShift()) {
        let samples=Int(ceil(240*dt)), h=dt/F(samples)
        let curl=tanh(2.25*cos(yaw)-5.5*sin(yaw))
        if !ready {gallop=run;carriage=walk;restBlend=rest;curlSide=curl}
        for _ in 0..<samples {
            // Keep the idle hook continuous when its preferred side changes.
            curlRate += (155*(curl-curlSide)-25*curlRate)*h
            curlSide += curlRate*h
            turn += (tanh(spin/7)-turn)*(1-exp(-h*11))
            gallop += (run-gallop)*(1-exp(-h*10))
            carriage += (walk-carriage)*(1-exp(-h*9))
            restBlend += (rest-restBlend)*(1-exp(-h*13))
            for j in chain.indices {
                let u=(F(j)+0.5)/F(chain.count)
                let wave=sin(phase-2.2*u)
                let flick=sin(clock*2.1-2.4*u)+0.29*sin(clock*4.35-3*u)
                let side=(0.20+0.51*u)*flick+carriage*0.25*wave
                let fan=cos(yaw)*pow(abs(cos(yaw)),2)*(0.28+0.41*u)
                let freeYaw=yaw+side*(1-0.72*gallop)-turn*(0.18+0.69*u)-fan+weight.roll*(0.32+0.22*u)
                let lift=0.38+1.82*u+0.36*sin(clock*2-u*3)+0.16*wave
                let idle=0.14+1.97*u*u+0.29*flick
                let stream=0.32-0.31*u+0.21*wave-0.14*pace+0.13*sin(u*6.7-0.4)
                let follow=0.49*weight.brace-0.25*weight.settle-0.22*weight.drive
                let freePitch=mix(mix(idle,lift,carriage),stream,gallop)+follow*(1-0.45*u)
                let targetYaw=mix(freeYaw,yaw+tanh(5*sin(yaw))*3.6*u*u,restBlend)
                let targetPitch=mix(freePitch,-0.62*(1-u)+0.13*u,restBlend)
                var link=chain[j]
                if !ready {link.yaw=targetYaw;link.pitch=targetPitch}
                let rate=38-24*u
                let drag=2*rate*(1-0.26*u)
                link.yawRate += (rate*rate*(targetYaw-link.yaw)-drag*link.yawRate)*h
                link.pitchRate += (rate*rate*(targetPitch-link.pitch)-drag*link.pitchRate)*h
                link.yaw += h*link.yawRate
                link.pitch += h*link.pitchRate
                chain[j]=link
            }
            ready=true
        }
    }
    func points(_ origin:CGPoint,_ depth:F)->[CGPoint] {
        var result=[origin],p=origin
        let length:F=37/F(chain.count)
        for link in chain {
            let r=length*cos(link.pitch)
            p.x -= r*sin(link.yaw)
            p.y -= r*cos(link.yaw)*depth+length*sin(link.pitch)
            if p.y>22 {p.y=22}
            result.append(p)
        }
        return result
    }
}
