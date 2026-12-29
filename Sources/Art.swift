// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit
func color(_ hex:Int, _ opacity:F = 1) -> CGColor {
    CGColor(srgbRed:F(hex>>16)/255, green:F((hex>>8)&255)/255,blue:F(hex&255)/255,alpha:opacity)
}
let ink=color(0x111117), white=color(0xfffdf6)
func oval(_ c:CGContext,_ x:F,_ y:F,_ w:F,_ h:F,_ col:CGColor) {
    c.setFillColor(col); c.fillEllipse(in:CGRect(x:x-w/2,y:y-h/2,width:w,height:h))
}
func stroke(_ c:CGContext,_ col:CGColor,_ width:F) {
    c.setStrokeColor(col); c.setLineWidth(width); c.strokePath()
}
func pt(_ x:F,_ y:F) -> CGPoint {.init(x:x,y:y)}
func fillPath(_ c:CGContext,_ points:[CGPoint],_ col:CGColor) {
    c.addLines(between:points);c.closePath();c.setFillColor(col);c.fillPath()
}
// Screen-space projection of a suspended skeleton, in local points (y down).
// The grip never rotates with the cat. Angles are absolute so child links
// do not inherit the parent's rotation twice.
struct SuspendedPose {
    let carry:Carry, side:F, front:F, clock:F
    let chest:CGPoint, pelvis:CGPoint, head:CGPoint, headTilt:F, look:F
    static let grip=pt(9,-29)
    static func below(_ p:CGPoint,_ angle:F,_ distance:F,_ offset:F=0)->CGPoint {
        pt(p.x-distance*sin(angle)+offset*cos(angle),p.y+distance*cos(angle)+offset*sin(angle))
    }
    init(_ m:Motion) {
        let h=m.carry
        carry=h; clock=m.clock
        side=sin(m.yaw);front=cos(m.yaw)
        let yaw=m.yaw+m.neck
        // Turn slightly toward the viewer in profile, retaining a full rear view.
        look=yaw-0.32*sin(yaw)
        let headDir=sin(look)
        let rise=h.stretch, angle=h.angle
        let breathing=sin(clock*2.1)
        chest=Self.below(Self.grip,angle,30+1.8*rise+0.32*breathing,1.8*side)
        pelvis=Self.below(chest,h.hip.value,16.8+1.8*rise,-4.8*side)
        let headOffset=8.4*side+4.8*headDir
        let drop=23.6+1.3*cos(look)+0.65*rise+0.34*breathing
        head=Self.below(Self.grip,angle*0.60,drop,headOffset)
        headTilt=0.17*headDir+0.48*angle-0.05*h.flutter-0.06*headDir*rise
    }
    var spine:CGPoint {
        Self.below(chest,0.5*(carry.angle+carry.hip.value),8,-4.4*side)
    }
    var root:CGPoint {Self.below(pelvis,carry.hip.value,-2,-4.1*side)}
    func nape(_ depth:F,_ offset:F=0)->CGPoint {
        Self.below(Self.grip,carry.angle,depth,offset+1.8*side*depth/30)
    }
    func leg(_ j:Int)->(joint:CGPoint,toe:CGPoint,knee:F) {
        let fore=j>=2, dir:F=j%2==0 ? -1:1
        let base=fore ? chest:pelvis
        let angle=fore ? carry.angle:carry.hip.value
        let width=dir*(fore ? 5.8:5.4)*front
        let depth=dir*side
        let joint=Self.below(base,angle,-0.5-1.7*depth,width+(fore ? 4.8:-0.8)*side)
        let swing=carry.legs[j]
        let drift=0.78*tanh(swing.value/0.78)
        let lift=max(0,-carry.stretch)
        let bend=lift*(fore ? 4.6:5.8)+1.35*abs(tanh(swing.rate/4))
        let length:F=(fore ? 16.3:17.9)-bend+1.3*carry.stretch-1.4*depth
        let spread=dir*(fore ? 3.7:1.6)*front
        let reach=side*((fore ? 5.5:-0.7)+depth*(fore ? 3.9:-3.9))
        let toe=Self.below(joint,drift,length,spread+reach+side*bend*0.66)
        return (joint,toe,(fore ? -1:1)*side*(2.1+bend*0.8)+1.6*drift)
    }
    func tailPoints()->[CGPoint] {
        var p=root, points=[p]
        let tail=carry.tail.value
        for j in 0..<14 {
            let u=(F(j)+0.5)/14
            let drag=mix(carry.hip.value,tail,u)
            let hook=carry.curl.value*(1.46-1.08*u)
            let flick=(0.10+0.20*u)*sin(2.6*clock-3.6*u)
            let curlIn=(0.55+0.45*abs(carry.curl.value))*carry.curl.value
            let angle=drag-hook+flick+0.22*side*carry.stretch*u+1.21*curlIn*pow(u,4)
            p=Self.below(p,angle,31/14)
            points.append(p)
        }
        return points
    }
}

// A toasted little fish pinned under the nearer forepaw. The two bites
// shorten the fish from the nose while the forked tail flicks up.
private func drawSnack(_ c:CGContext,_ pose:IdlePose,_ side:F,_ mouth:CGPoint,_ outline:Bool) {
    guard pose.food>0.001 && pose.remaining>0.001 else {return}
    c.saveGState();defer {c.restoreGState()}
    c.setAlpha(pose.food)
    // Keep the pin fixed through the first bite. For the second, draw
    // the tail past the lips rather than shrinking the fish and its markings.
    let cut=24*(1-pose.remaining)
    let up=pose.remaining>0.99 ? 3.5*(1-pose.food):0
    let angle = -0.04+0.078*pose.bite+0.32*pose.pull
    // Rotate around the cut edge. Once caught it travels with the jaw.
    let x=mix(15.1+cut*cos(angle),side*mouth.x,pose.catchFish)
    let y=mix(22.2-up-1.2*pose.bite+cut*sin(angle),mouth.y,pose.catchFish)
    c.translateBy(x:side*x,y:y)
    c.scaleBy(x:side,y:1)
    c.rotate(by:angle)
    // Fold the two tips together as they disappear under the chin.
    let close=ease(1-pose.remaining/0.24)
    c.scaleBy(x:1-0.55*close,y:1-0.94*close)
    c.translateBy(x:-cut,y:0)
    if cut>0 {
        // A shallow, scalloped bite mark. Clip both the rim and the paint.
        c.move(to:pt(cut-2,-9))
        c.addLine(to:pt(cut-1.1,-3.9))
        c.addQuadCurve(to:pt(cut,-0.6),control:pt(cut+1.7,-2.7))
        c.addQuadCurve(to:pt(cut-0.9,4.3),control:pt(cut+2.2,2.3))
        c.addLine(to:pt(cut-2,9))
        c.addLine(to:pt(29,9));c.addLine(to:pt(29,-9));c.closePath();c.clip()
    }
    c.move(to:pt(0,0))
    c.addCurve(to:pt(17.6,-1.5),control1:pt(2.4,-6.0),control2:pt(10.5,-4.3))
    c.addQuadCurve(to:pt(24,-5.4),control:pt(20,-4.8))
    c.addLine(to:pt(22.7,0));c.addLine(to:pt(24,4.5))
    c.addQuadCurve(to:pt(17.6,1.2),control:pt(20,3.7))
    c.addCurve(to:pt(0,0),control1:pt(10,4.8),control2:pt(2.8,5.4))
    c.closePath()
    c.setFillColor(outline ? white:color(0xe7a552))
    c.setStrokeColor(outline ? white:color(0x80411f))
    c.setLineWidth(outline ? 3.8:0.96)
    c.drawPath(using:.fillStroke)
    if outline {return}
    c.move(to:pt(2,0.52))
    c.addQuadCurve(to:pt(16.9,0.45),control:pt(7,5.1))
    c.setFillColor(color(0xffdf98));c.fillPath()
    for x:F in [8.2,11.5,14.8] {
        c.move(to:pt(x,-2.3));c.addLine(to:pt(x-1.3,0.15))
        stroke(c,color(0xa7582f),0.95)
    }
    oval(c,4.4,-0.85,1.9,1.9,color(0x392638))
}

// All markings use the existing head, spine and tail coordinates. Coat
// selection is a rendering choice and never resets the motion simulation.
enum Coat: Equatable {
    case black, ginger, cow, blue, snow, calico
    case custom(CustomCoat)

    // Adoption and the preset strip only list the six built-in coats.
    static let allCases: [Coat] = [.black,.ginger,.cow,.blue,.snow,.calico]
    var design: CustomCoat? {
        if case .custom(let design) = self { return design }
        return nil
    }
    var rawValue: String {
        switch self {
        case .black: return "black"
        case .ginger: return "ginger"
        case .cow: return "cow"
        case .blue: return "blue"
        case .snow: return "snow"
        case .calico: return "calico"
        case .custom: return "custom"
        }
    }
    static func saved(in prefs: UserDefaults) -> Coat {
        let id = prefs.string(forKey:"coat")
        if id == "custom", let saved = CustomCoat.saved(in:prefs) { return .custom(saved) }
        return allCases.first { $0.rawValue == id } ?? .black
    }
    var title: String {
        switch self {
        case .black: return "黑猫"
        case .ginger: return "橘虎斑"
        case .cow: return "奶牛"
        case .blue: return "蓝灰"
        case .snow: return "白猫"
        case .calico: return "三花"
        case .custom: return "我的猫"
        }
    }
    var paint: FurColors {
        switch self {
        case .black: return .original
        case .ginger: return .ginger
        case .cow: return .cow
        case .blue: return .blue
        case .snow: return .snow
        case .calico: return .calico
        case .custom(let design): return design.paint
        }
    }
}

struct FurColors {
    let body, crown, marking, near, far, innerEar, line: CGColor
    static let original=FurColors(0x101016,0x16161e,0x101016,0x111118,0x08080e,0x56444a)
    static let ginger=FurColors(0xf8a34b,0xffbf69,0xbb541b,0xe68b3b,0xc87132,0xd96f56)
    static let cow=FurColors(0xfffbf4,0xfffdf8,0x22232e,0xf1ece8,0xbdbac3,0xe49a98,0x878795)
    static let blue=FurColors(0x707b8e,0x8e9aaa,0x445069,0x616e82,0x424f63,0xd99ca4)
    static let snow=FurColors(0xfffdf9,0xffffff,0xc2c2cd,0xe9ecf4,0xb6bfd1,0xf09f9f,0x8e96a8)
    static let calico=FurColors(0xfff9ef,0xfffcf3,0x352d32,0xf7e7da,0xc4afb0,0xe38382,0x9e877b)
    static let marmalade=color(0xef8b36), cream=color(0xffdfa5), belly=color(0xffce84)
    init(_ base:Int,_ top:Int,_ pattern:Int,_ light:Int,_ dark:Int,_ ear:Int,_ edge:Int=0xfffdf6) {
        body=color(base);crown=color(top);marking=color(pattern)
        near=color(light);far=color(dark);innerEar=color(ear);line=color(edge)
    }
    func leg(_ depth:F)->CGColor {
        let a=near.components!,b=far.components!
        return CGColor(srgbRed:mix(a[0],b[0],depth),green:mix(a[1],b[1],depth),
                       blue:mix(a[2],b[2],depth),alpha:1)
    }
}

private extension Coat {
    func tailColor(_ t:F,_ base:CGColor)->CGColor {
        switch self {
        case .ginger:
            if t>0.87 {return FurColors.cream}
            return (t>0.66 && t<0.79) || (t>0.40 && t<0.54) ? paint.marking:base
        case .cow: return t>0.82 ? paint.crown:paint.marking
        case .blue,.snow: return paint.body
        case .calico: return t>0.84 ? paint.crown:(t>0.48 ? FurColors.marmalade:paint.marking)
        case .custom(let design): return design.tailColor(t)
        default: return base
        }
    }

    private static let silver = gradient([0x818b9d,0x737f91,0x636f82])
    private static let pearl = gradient([0xfffdf9,0xf9faff,0xe2e6ef])
    private static func gradient(_ stops:[Int])->CGGradient {
        CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB)!,
                   colors:stops.map {color($0)} as CFArray,locations:[0,0.54,1])!
    }

    // Work inside the actual swept torso. Positive t goes from hips to
    // shoulders. Widths and offsets follow the curved spine, including rolls.
    func flank(_ c:CGContext,clip:CGPath,hip:CGPoint,spine:CGPoint,chest:CGPoint,head:CGPoint,root:CGPoint) {
        let dx=chest.x-hip.x,dy=chest.y-hip.y
        let length=hypot(dx,dy)
        guard length>0.01 else {return}
        let across=pt(-dy/length,dx/length)
        let view=dx/length
        let side=ease(abs(dx)/14)
        func at(_ t:F,_ h:F)->CGPoint {
            let k=unit(t), arch=2*k*(1-k)
            return pt(hip.x+t*dx+arch*(spine.x-hip.x-0.5*dx)+h*across.x,
                      hip.y+t*dy+arch*(spine.y-hip.y-0.5*dy)+h*across.y)
        }
        c.saveGState();defer {c.restoreGState()}
        c.addPath(clip);c.clip()
        let reveal=ease((length-1.5)/4.0)
        c.setAlpha(reveal)

        // Each colour has a continuous edge on either side. On a turn,
        // uncover the opposite flank gradually, without flipping a decal.
        func saddle(_ from:F,_ to:F,_ depth:F,_ sweep:F,_ tint:CGColor) {
            let span=to-from
            func seam(_ t:F,_ edge:F,_ bias:F=0)->CGPoint {
                let profile=edge*view
                let width=mix(6.9,depth,abs(view))
                let offset=edge*(width+bias*(0.5+0.5*side))-(13.7-depth)*view
                // In the rear view the two sides wrap around the rump.
                // Stagger their edges so the flank never turns into a belt.
                let shoulder=from>0
                let lift=shoulder ? 0.22 : -0.23
                let skew=(lift*edge+(0.5-t)*0.13)*(1-side)
                let biasX=shoulder ? 3.1 : -2.6
                let edgeOffset=(biasX-2.1*edge*abs(t-0.54))*(1-side)
                return at(from+span*(t+profile*sweep+skew),offset+edgeOffset)
            }
            c.move(to:seam(0.04,-1))
            c.addCurve(to:seam(0.70,-1,0.3),control1:seam(0.21,-1,3.7),control2:seam(0.47,-1,-3.1))
            c.addCurve(to:at(to,-5.7*view+(from>0 ? 3.8:-2.4)*(1-side)),control1:seam(0.91,-1,0.3),control2:seam(1.0,-1,-3.6))
            c.addCurve(to:seam(0.71,1,0.3),control1:seam(1.0,1,-3.6),control2:seam(0.96,1,0.9))
            c.addCurve(to:seam(0.04,1),control1:seam(0.44,1,-1.5),control2:seam(0.31,1,3.2))
            c.addCurve(to:seam(0.04,-1),control1:seam(-0.15,1,-2.9),control2:seam(0.16,-1,-2.9))
            c.closePath();c.setFillColor(tint);c.fillPath()
        }
        if self == .cow || self == .calico {
            // Continue the ink underneath the tail where it exits the back.
            // This bridges the seam in a seated, foreshortened pose.
            let offset=pt(root.x-hip.x,root.y-hip.y)
            c.move(to:pt(hip.x-0.25*offset.x,hip.y-0.25*offset.y))
            c.addLine(to:pt(hip.x+2.55*offset.x,hip.y+2.55*offset.y))
            stroke(c,paint.marking,7.2)
        }
        switch self {
        case .cow:
            saddle(mix(-0.52,-0.86,side),mix(1.29,0.395,side),9.45,-0.11,paint.marking)
            if side>0 {
                c.setAlpha(reveal*side)
                saddle(0.59,0.86,5.55,0.08,paint.marking)
            }
        case .calico:
            saddle(mix(-0.52,-0.86,side),mix(0.83,0.24,side),9.3,-0.092,paint.marking)
            saddle(mix(0.32,0.21,side),mix(1.54,0.875,side),9.18,0.085,FurColors.marmalade)
        case .ginger:
            // Warm belly and tapered tabby stripes, spaced along the spine.
            c.setAlpha(reveal*side)
            let sign:F=view<0 ? -1:1
            func flankPoint(_ t:F,_ y:F)->CGPoint {at(t,y*sign)}
            c.move(to:flankPoint(-0.40,12))
            c.addCurve(to:flankPoint(1.0,4.25),control1:flankPoint(0.03,3.8),control2:flankPoint(0.67,9.2))
            c.addCurve(to:flankPoint(1.69,10),control1:flankPoint(1.24,0.4),control2:flankPoint(1.58,2.6))
            c.addLine(to:flankPoint(1.7,22));c.addLine(to:flankPoint(-0.4,22))
            c.closePath();c.setFillColor(FurColors.belly);c.fillPath()
            for (t,tip,w):(F,F,F) in [(-0.05,1.5,0.091),(0.218,-2.35,0.076),(0.473,0.45,0.084)] {
                c.move(to:flankPoint(t-w,-15))
                c.addCurve(to:flankPoint(t+0.08,tip),control1:flankPoint(t-w,-8),control2:flankPoint(t-0.046,tip-1.2))
                c.addCurve(to:flankPoint(t+w,-15),control1:flankPoint(t+0.124,tip-1.9),control2:flankPoint(t+0.01,-6.2))
                c.closePath();c.setFillColor(paint.marking);c.fillPath()
            }
        case .snow,.blue:
            // Soft cool reflected light separates chest and forelegs.
            let snow=self == .snow
            let mid=at(0.5,0)
            let g=snow ? Self.pearl:Self.silver
            c.drawLinearGradient(g,start:pt(mid.x,mid.y-10),end:pt(mid.x,mid.y+10),
                                 options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
            oval(c,head.x,head.y+2.1,30.8,26.5,color(snow ? 0x939fb9:0x374256,0.20))
        case .black,.custom:break
        }
    }

    func mask(_ c:CGContext,side a:F,front b:F) {
        guard self != .black else {return}
        c.saveGState();defer {c.restoreGState()}
        c.addEllipse(in:CGRect(x:-15.4,y:-13.05,width:30.8,height:26.1));c.clip()
        let nose=10.5*a
        let visible=ease((b+0.35)*1.5)
        if self == .ginger {
            c.setAlpha(ease((b+0.25)*2))
            for d:F in [-1,0,1] {
                let x=7.5*a+5*d
                let end=pt(x-1.35*d,-4.1-2.3*abs(d))
                c.move(to:pt(x-1.95,-14))
                c.addQuadCurve(to:end,control:pt(x-1.9-d,-6.8))
                c.addQuadCurve(to:pt(x+1.95,-14),control:pt(x+1.5-d,-6.9))
                c.setFillColor(paint.marking);c.fillPath()
            }
            for d:F in [-1,1] {
                oval(c,nose+d*2.8,10.4,10.7,7.4,FurColors.cream)
            }
        } else if self == .blue || self == .snow {
            let snow=self == .snow
            c.setAlpha(visible)
            oval(c,nose,12.5,19,13,color(snow ? 0xe5eaf4:0xa7b0be,0.5))
        } else {
            // Keep the white blaze over the muzzle. The calico's dark
            // patch is taller and the ginger side ends above the cheek.
            let calico=self == .calico
            for d:F in [-1,1] {
                c.saveGState();c.scaleBy(x:d,y:1)
                let offset:F=calico ? (d>0 ? 7.6:0.2):(d>0 ? 4.4:3.6)
                let x=nose*d,top=x-2.1+visible*offset
                let dip:F=calico ? (d>0 ? 4.0:9.3):7.2
                let bridge=calico ? (d>0 ? 3.2:1.6):2.25
                c.move(to:pt(top,-15));c.addLine(to:pt(17,-15))
                c.addLine(to:pt(17,mix(14,dip,visible)))
                c.addCurve(to:pt(x+bridge*visible-0.6*(1-visible),0),control1:pt(10,dip+1.7),control2:pt(x+3,dip))
                c.addQuadCurve(to:pt(top,-15),control:pt(x+(calico ? d*1.5:0.3),-6))
                c.setFillColor(calico && d>0 ? FurColors.marmalade:paint.marking)
                c.fillPath();c.restoreGState()
            }
        }
    }
}

private enum CatInk {
    static let iris=color(0xf2c575)
    static let foreleg=color(0x1b1b24)
    static let whisker=color(0x817981,0.5)
    static let pupil=color(0x08080e)
    static let rearTail=color(0x20202a)
    static let tip=color(0x24242d)
    static let pink=color(0xf29298)
    static let shine=color(0xffbdaf)
}

// Sample each tapered curve once. Keep the original round caps and the
// individual antialiased edges for both the rim and the coat.
private struct FurSegment {
    static let steps=10
    let start:CGPoint, end:CGPoint, width:F
    static func append(to segments:inout [FurSegment],_ p:CGPoint,_ q:CGPoint,_ r:CGPoint,_ u:F,_ v:F,_ w:F) {
        var previous=p
        for i in 1...steps {
            let t=F(i)/F(steps),k=1-t
            let next=pt(k*k*p.x+2*k*t*q.x+t*t*r.x,k*k*p.y+2*k*t*q.y+t*t*r.y)
            let h=t-0.5/F(steps),l=1-h
            segments.append(Self(start:previous,end:next,width:l*l*u+2*l*h*v+h*h*w))
            previous=next
        }
    }
}

// Desktop only, on an opaque, axis-aligned paint pass. Visit the strokes
// in reverse paint order. Each device row stores just one guaranteed
// opaque span. Never bridge a gap: if uncertain, keep the original stroke.
private struct OpaqueSpan {
    var low=F.infinity, high = -F.infinity
    mutating func include(_ a:F,_ b:F) {
        if a<=high && b>=low {low=min(low,a);high=max(high,b)}
        else if b-a>high-low {low=a;high=b}
    }
    static func hidden(_ segments:[FurSegment],_ knots:[CGPoint],_ wrap:F,
                       _ rim:F,_ face:CGAffineTransform,_ t:CGAffineTransform)->(UInt64,UInt64) {
        let scale=t.a
        guard scale>=0.55,scale<=3,segments.count<=64,knots.count<=64 else {return (0,0)}
        let middle=CGPoint(x:face.tx,y:face.ty).applying(t)
        let radius=min((15.4+rim/2)*hypot(face.a,face.b),(13.05+rim/2)*hypot(face.c,face.d))
        // Restrict the lookup to the body. Outside these rows draw as usual.
        let top = -Int(ceil(48*scale))
        var rows=Array(repeating:OpaqueSpan(),count: -2*top)
        // Only use whole pixels strictly inside a later opaque disk. The
        // sub-pixel guard also protects against path flattening at the edges.
        func cover(_ x:F,_ y:F,_ r:F) {
            let a=max(0,Int(ceil(y-r))), b=min(rows.count,Int(floor(y+r)))
            guard a<b else {return}
            for i in a..<b {
                let dy=abs(F(i)+0.5-y)+0.5, dx=sqrt(max(0,r*r-dy*dy))
                rows[i].include(x-dx,x+dx)
            }
        }
        cover(middle.x,middle.y-F(top),radius*scale-0.5)
        func obscured(_ s:FurSegment,addCoverage:Bool)->Bool {
            let r=(s.width+rim)*scale/2
            let p=s.start.applying(t),q=s.end.applying(t)
            let x=(p.x+q.x)/2, y=(p.y+q.y)/2-F(top)
            // A round line contains its midpoint disk and fits inside an
            // expanded one. Test the full support of every touched pixel.
            let outer=r+hypot(p.x-q.x,p.y-q.y)/2+0.5
            let a=Int(floor(y-outer)),b=Int(ceil(y+outer))
            var hidden=a>=0 && b<=rows.count
            if hidden {
                for i in a..<b {
                    let dy=max(0,abs(F(i)+0.5-y)-0.5)
                    let dx=sqrt(max(0,outer*outer-dy*dy))
                    if floor(x-dx)<rows[i].low || ceil(x+dx)>rows[i].high {hidden=false;break}
                }
            }
            if !hidden && addCoverage {cover(x,y,r-0.5)}
            return hidden
        }
        var mask:UInt64=0, tail:UInt64=0
        for j in segments.indices.reversed() where obscured(segments[j],addCoverage:true) {
            mask |= 1 << j
        }
        // The first tail pass is behind the body. Never hide a foreground
        // stroke, or let the tail contribute coverage to a paw or the face.
        for j in 1..<knots.count {
            let u=(F(j)-0.5)/F(knots.count-1)
            let s=FurSegment(start:knots[j-1],end:knots[j],width:6+1.55*wrap-3.48*u*u)
            if obscured(s,addCoverage:false) {tail |= 1 << j}
        }
        return (mask,tail)
    }
}


func drawCat(_ c:CGContext,_ m:Motion,_ size:F,coat:Coat = .black,
             vault:F=0,groundShadow:F=1,desktopPixels:F=0) {
    c.saveGState(); defer {c.restoreGState()}
    let translucent=m.opacity<0.995
    if translucent {
        c.setAlpha(m.opacity)
        if desktopPixels>0 && !m.release.active && m.grip==0 {
            // Keep a full layer for flight: its shadow stays on the floor.
            let r=ceil(76*size)+3
            c.beginTransparencyLayer(in:CGRect(x:-r,y:-r,width:2*r,height:2*r),auxiliaryInfo:nil)
        } else {c.beginTransparencyLayer(auxiliaryInfo:nil)}
    }
    defer { if translucent { c.endTransparencyLayer() } }
    c.scaleBy(x:size,y:size); c.setLineJoin(.round); c.setLineCap(.round)
    let mood=IdlePose(m.life)
    let t=m.sleep, nest=m.napSide, seated=ease(m.sit)
    let fold=ease((t-0.19)/0.54), s=ease((t-0.26)/0.52)
    let chin=ease((t-0.35)/0.51), wrap=ease((t-0.37)/0.58)
    let dream=ease((t-0.91)/0.09)
    let forward=sin(F.pi*ease((t-0.14)/0.61))
    let doze=m.restClock/3.6, cycle=doze-floor(doze)
    let rise=0.5-0.5*cos(doze*tau)
    let flutter=dream*(ease(1-abs(cycle-0.72)/0.034)+0.56*ease(1-abs(cycle-0.795)/0.028))
    let held=m.grip, h=m.carry
    let air=SuspendedPose(m), pickup=Pickup(h)
    let toss=m.release.active && m.release.tumbling ? m.release:Release()
    // A jump over the sill uses the same articulated reach, without a roll.
    let ball=toss.tuck, leap=max(toss.extend,vault), side=toss.sign
    let rollAngle=toss.rotation
    let headFold=toss.headFold,foreFold=toss.foreFold,rearFold=toss.rearFold
    let along=vault>0 ? m.napSide:toss.direction.x, depth=toss.direction.y
    // Let the forepaws reach into the flight before folding in toward the chin.
    // Keep the head, paws and tail articulated throughout each turn.
    let flex=sin(rollAngle*2)*ball
    func posePoint(_ start:CGPoint,_ flying:CGPoint,_ rolling:CGPoint,_ fold:F=ball)->CGPoint {
        let x=mix(start.x,flying.x,leap),y=mix(start.y,flying.y,leap)
        return pt(mix(x,rolling.x,fold),mix(y,rolling.y,fold))
    }
    func offset(_ p:CGPoint,_ y:F)->CGPoint {pt(p.x,p.y+y)}
    let landing=h.landing, rear=h.rearLanding, recoil=h.rebound
    let fall=h.strength*sin(F.pi*unit(h.releaseAge/0.17))
    let tap=m.tap*(1-fold), run=m.runBlend*(1-s)*(1-held), lean=m.drift
    let hit=max(m.left.contact,m.right.contact)*(1-fold)
    let wrist=max(m.left.arch,m.right.arch)*(1-fold)
    let shift=(m.right.reach-m.left.reach)*(1-fold)
    func blend(_ p:CGPoint,_ q:CGPoint,_ f:F)->CGPoint {pt(mix(p.x,q.x,f),mix(p.y,q.y,f))}
    let a=lean, b=cos(m.yaw), turn=abs(a), breath=sin(m.clock*2.1)
    let active=m.moving*(1-s)*(1-held), walking=active*(1-run)
    let walk=m.walkPhase*tau, sprint=m.runPhase*tau
    let pose=m.weight
    let sway=walking*sin(walk)*0.92
    let stretch=run*active*cos(sprint-2.35)*(1-0.70*pose.brace)+0.50*pose.drive
    // A running cat rounds the spine on the gathered beat and extends on flight.
    let gather=max(0,-stretch)
    let springBack=m.brake*(1-s)
    let shoulderLead=0.72*walking*sin(walk+0.55)+0.93*stretch
    let bob=walking*0.82*cos(2*walk-0.9)+run*active*(1.65*cos(2*sprint-2.0)-1.45)
    let dip=m.brake*2.6+abs(m.bank)*1.5+4.5*landing-1.45*recoil-2.65*fall+3.3*hit-1.85*wrist+2*m.waking
    let hop=bob+dip
    let hipLoad=4.7*pose.coil-1.65*pose.drive+1.45*pose.settle
    let chestLoad=3.0*pose.coil-2.4*pose.drive+3.85*pose.brace-1.55*pose.settle
    let surge=2.7*pose.brace-1.45*pose.settle-2.35*pose.coil
    let bank=pose.roll
    let hipZ:F = -12.6-2.85*stretch+springBack+2.9*pose.settle-1.2*pose.coil
    let hipY=4.45+hop-0.55*dip-0.75*gather+hipLoad+3.0*rear-1.6*landing-1.0*recoil-2.8*fall
    func project(_ z:F,_ y:F,_ side:F=0)->CGPoint {pt(z*a+side*b,y+0.40*(z*b-side*a))}
    let hip=blend(project(hipZ,hipY,sway-1.25*bank),pt((-7.3-6.4*mood.raise-0.9*mood.heave)*nest,12.4-12.4*mood.raise),seated)
    let curled=blend(hip,pt(-10.8*nest,12.1-1.15*rise),s)
    let hipPose=offset(blend(curled,air.pelvis,held),pickup.hipY)
    let pelvis=posePoint(hipPose,pt(-13*along,1+6*depth),pt(-8.7*side,5.4+0.9*flex),rearFold)
    let chestZ=10.3+1.65*stretch+shoulderLead+surge
    let chestY=4.05+hop+0.32*breath+0.55*springBack+chestLoad
    let shoulders=project(chestZ+tap,chestY,-sway+3.7*bank+1.9*shift)
    let washShift=1.65*mood.paw+0.75*mood.bow-2.55*mood.rub
    let chestX=4.5+5.1*mood.elongate+4.5*mood.lean-washShift+2.4*mood.pin
    let bowDrop=10.4*mood.stretch-0.81*mood.heave+1.65*mood.bow-1.6*mood.sweep+0.92*mood.rub
    let chestDrop=bowDrop+5.7*mood.lean+2.5*mood.bite-1.8*mood.yawn-1.4*mood.swallow
    let sittingChest=blend(shoulders,pt(chestX*nest,2.2+0.39*breath+chestDrop),seated)
    let lowChest=blend(sittingChest,pt(4*nest,14.2-1.55*rise),fold)
    let upper=offset(blend(lowChest,air.chest,held),pickup.chestY)
    let chest=offset(posePoint(upper,pt(10*along,-2.5-4*depth),pt(3.2*side,4.5-0.8*flex)),2.65*toss.brace)
    let nod=0.36*bob+0.86*dip+0.52*breath+1.95*run+0.46*stretch
    let skullZ=14.7+2.75*stretch+springBack+1.23*surge+1.35*pose.drive
    let skullY = -10.2+nod+0.9*chestLoad+1.6*abs(bank)
    let skull=project(skullZ+tap,skullY,-sway+6.5*bank+2.15*shift)
    let aim=tanh((m.last.x-m.pos.x)/22)
    let gazeLift=tanh((m.last.y-m.pos.y)/22)
    let standing=pt(skull.x+3*(m.facing-a)+1.8*aim*mood.look,
                    skull.y+1.2*(m.lift-b)-2.1*gazeLift*mood.look-1.1*mood.notice)
    let nextBite=mood.secondBite
    let mealReach=5.9*mood.lean+7.7*nextBite-3.1*mood.pull+1.5*mood.sniff
    let groomShift=1.45*mood.rub-1.35*mood.sweep-0.55*mood.bow+0.43*mood.brush
    let headX=6.9+4.35*forward+2.0*mood.tilt+11.7*mood.elongate+mealReach+groomShift
    let dipChin=4.6*mood.bow+1.85*mood.lick-1.3*mood.sweep+1.2*mood.rub
    let nodDown=dipChin+17.55*mood.stretch-1.1*mood.heave
    let lowering=16.4*mood.lean+6.4*mood.bite+4.2*mood.sniff-1.1*mood.pull
    let eating=lowering+0.36*mood.chew-2.6*mood.swallow-1.2*mood.lips+0.8*mood.relish
    let headY = -13.65+0.45*breath+9.8*fold+nodDown+eating-4.4*mood.yawn
    let sitHead=pt(nest*headX,headY)
    let sleepy=pt(nest*11.3,12.35-0.76*(0.5-0.5*cos((doze-0.08)*tau)))
    let headPose=offset(blend(blend(blend(standing,sitHead,seated),sleepy,chin),air.head,held),pickup.headY)
    let head=posePoint(headPose,pt(15.5*along,-10.1-5*depth),pt((7.3-0.65*flex)*side,-0.9),headFold)
    let faceYaw=m.yaw+m.neck
    let soften=0.44*mood.tilt+0.25*mood.bow+0.40*mood.yawn+0.18*mood.lean+0.42*mood.rub
    let face=m.napLook+((1-chin)*0.20-soften+0.17*mood.stretch)*nest
    let restYaw=mix(faceYaw+m.life.glance*mood.look,face,seated)
    let baseLook=mix(restYaw,air.look,held)
    let flightYaw=atan2(along,-depth)-0.31*along
    let view=flightYaw+atan2(sin(side*0.66-flightYaw),cos(side*0.66-flightYaw))*headFold
    let lookDelta=view-baseLook
    let lookYaw=baseLook+atan2(sin(lookDelta),cos(lookDelta))*(1-(1-leap)*(1-headFold))
    // Share one face transform between mouth, chin and fish. This includes
    // the nod, turn and perspective compression in both directions.
    let faceSin=sin(lookYaw),faceCos=cos(lookYaw)
    let tilt=0.22*bank*b+0.11*a*pose.brace-0.055*a*pose.drive
    let pitch=tilt+0.12*m.bank+0.035*sway+0.08*faceSin*m.brake
    let nuzzle=0.10*mood.bow+0.063*mood.lick+0.31*mood.rub-0.19*mood.sweep
    let poseTilt=0.14*mood.lean+0.075*mood.bite-0.17*mood.pull-0.13*mood.swallow
    let curious=nest*(0.31*mood.tilt+nuzzle-0.09*mood.yawn+poseTilt+0.061*mood.tailSweep)
    let tiltBase=mix(mix(pitch+0.12*shift,-0.14*nest,chin),air.headTilt,held)+curious
    let headRoll=side*(0.46+0.06*flex)
    let nodAngle=mix(tiltBase,headRoll,headFold)+faceSin*(0.065*pickup.load-0.12*pickup.pull+0.046*pickup.settle)-0.10*side*leap
    let faceTransform=CGAffineTransform(translationX:head.x,y:head.y)
        .rotated(by:nodAngle).scaledBy(x:1-0.155*faceSin*faceSin,y:1-0.085*s-0.045*hit+0.025*held)
    let faceY=2.15+1.2*faceCos-1.8*mood.yawn-0.64*gazeLift*mood.look
    let nibble=0.92*mood.chomp+0.74*mood.chew
    let lips=pt(11.9*faceSin,faceY+5.55)
    let mouth=pt(lips.x,lips.y+2.5+1.3*nibble).applying(faceTransform)
    let blink=max(mood.blink,mood.squint)
    let closed=max(blink*(1-tap),m.eyelids,ease(toss.fold(-0.069,0.096)))
    let sitRoot=blend(project(hipZ-5.4,hipY-0.45,sway-1.85*bank),pt((-12-6*mood.raise)*nest,14.8-16*mood.raise),seated)
    let tailBase=offset(blend(blend(sitRoot,pt(-15.5*nest,10-0.45*rise),s),air.root,held),pickup.hipY)
    let root=posePoint(tailBase,pt(-16*along,6*depth),pt(-12.7*side,6.7),rearFold)
    var knots=m.tail.points(root,m.depth)
    let plumeAir=held>0 ? air.tailPoints():[]
    // Blend into the approved hooked silhouette only as the tail settles.
    let rest=(1-ease(m.tail.carriage))*(1-m.tail.restBlend)
    let hand=m.tail.curlSide
    let flick=sin(m.clock*2.1-2.4)
    let tip=pt(hand*(22.7+8.2*turn+3*flick-5.7*mood.tip),
               -25.8+3.7*turn+1.7*breath+3.3*mood.tip)
    let curve1=pt(hand*(25+turn*10),root.y+3)
    let curve2=pt(hand*(32+turn*7+1.2*flick),-21.6-1.1*turn)
    var floorPrev=pt(-12*nest,14.8),raisedTip=root
    let uncurl=1-(1-mood.raise)*(1-mood.plume)
    for j in knots.indices {
        let t=F(j)/F(knots.count-1), k=1-t
        func spline(_ p:F,_ q:F,_ r:F,_ v:F)->F {
            k*k*k*p+3*k*k*t*q+3*k*t*t*r+t*t*t*v
        }
        knots[j].x=mix(knots[j].x,spline(root.x,curve1.x,curve2.x,tip.x),rest)
        knots[j].y=mix(knots[j].y,spline(root.y,curve1.y,curve2.y,tip.y),rest)
        if seated==0 && held==0 && !toss.tumbling && vault<=0 {continue}
        let floorX=spline(root.x,-19*nest,-26*nest,(-33+2*flick)*nest)
        let floorY=spline(root.y,22,23.8,21.5+breath)
        let cx=spline(root.x,-30*nest,-29*nest,(3.4+0.95*rise)*nest)
        let cy=spline(root.y,12.8,26,21.1-0.48*rise)
        // Rotate links rather than cross-fading their endpoints. The seated
        // curve gradually opens to full length as it leaves the ground.
        var raised=pt(floorX,floorY)
        if uncurl>0 && j>0 {
            let atRest=pt(spline(-12*nest,-19*nest,-26*nest,(-33+2*flick)*nest),
                          spline(14.8,22,23.8,21.5+breath))
            let dx=(floorPrev.x-atRest.x)*nest,dy=floorPrev.y-atRest.y
            let length=mix(hypot(dx,dy),31.5/F(knots.count-1),uncurl)
            let lift=mix(mood.raise,mood.plume,t)
            let up=1.23+0.93*t+0.47*t*t*mood.tailSweep-0.055*mood.heave
            let angle=mix(atan2(dy,dx),up,lift)
            raisedTip.x-=nest*length*cos(angle)
            raisedTip.y-=length*sin(angle)
            raised=raisedTip
            floorPrev=atRest
        }
        let floor=blend(raised,pt(cx,cy),wrap)
        knots[j]=blend(knots[j],floor,seated)
        if held>0 {
            // The tip follows the hips later than the base. Keep the root attached.
            let drag=0.29*t*t*pickup.tailLag
            let hanging=offset(plumeAir[j],pickup.hipY*(1-0.52*t))
            knots[j]=blend(knots[j],hanging,held*(1-drag))
        }
        if toss.tumbling || vault>0 {
            let wave=sin((vault>0 ? m.clock:toss.age)*15-4*t)
            let trail=pt(root.x-along*t*33+depth*t*7,root.y+t*(6+4*wave+17*depth))
            let a=0.32+2.47*t
            let r=19.1+t*(1.3*wave-0.4)
            let ring=pt(-side*r*sin(a+0.36),2+r*cos(a+0.36))
            let curl=blend(root,ring,ease(t/0.38))
            // The root rises with the hips. The last links unfurl a beat later.
            let tailFold=toss.fold(0.025+0.037*t,0.20+0.093*t)
            let open=ease(toss.unroll/0.18)*(1-ease((toss.unroll-0.18)/0.15))
            let tipLift=t*t*open*toss.fade
            var uncoiled=posePoint(knots[j],trail,curl,tailFold)
            uncoiled.x-=side*13*tipLift
            uncoiled.y-=5*tipLift
            knots[j]=uncoiled
        }
    }
    let paint=coat.paint, classic=coat == .black, design=coat.design
    let body=paint.body, fur=paint.crown,eye=design?.eye ?? CatInk.iris
    let outline=classic ? white:paint.line
    let reachingFur=classic ? CatInk.foreleg:paint.near
    let lightFace=coat == .snow || coat == .ginger || design?.light == true
    let patched=coat == .cow || coat == .calico
    let flight=run*active*ease((-bob-1.35)/1.75)
    let altitude=(m.presented.y-m.pos.y)/size
    let shade=toss.tumbling ? 1-0.68*unit(altitude/72):1
    let contact=(1-held)*(1+0.44*held*pickup.support)*shade*groundShadow
    let shadowTint=color(0x211b2d,(0.029-0.012*flight)*contact)
    for j in 0..<5 {
        let width=mix(mix(52+15*turn+5*stretch,51,seated),67,s)-5*F(j)
        let shadowY=25+8*held*pickup.support+(toss.tumbling ? altitude:0)
        oval(c,0,shadowY,mix(width,43-4*F(j),ball),10-F(j),shadowTint)
    }
    if toss.tumbling {
        // The outline makes ground contact around a moving centre. Compress
        // along gravity, not the rotating spine, when the shoulders touch.
        let flatten=0.16*toss.compress+0.037*ball*abs(cos(rollAngle))
        let support=ball*(3.1+2.1*cos(rollAngle)+0.93*cos(2*rollAngle))
        c.translateBy(x:0,y:2+23*flatten+support)
        c.scaleBy(x:1+flatten*0.67,y:1-flatten)
        c.rotate(by:rollAngle)
        c.translateBy(x:0,y:-2)
    }
    var strikes=[(CGPoint,Strike)]()
    // Both passes use exactly the same projected joints and foot locks.
    // Resolve the pose once, preserving the near/far paint order.
    func legTint(_ dir:F)->CGColor {
        let shade=0.5+dir*a*0.5
        return classic ? CGColor(srgbRed:0.066-0.033*shade,green:0.066-0.033*shade,blue:0.094-0.04*shade,alpha:1):paint.leg(shade)
    }
    let leftLeg=legTint(-1),rightLeg=legTint(1)
    var reaching=[(CGPoint,CGPoint,CGPoint,F,CGColor?)]()
    let steps=FurSegment.steps
    var strokes=[FurSegment]()
    strokes.reserveCapacity(7*steps)
    struct ProjectedLeg {
        let start:Int,toe:CGPoint,palm:F,pressure:F,far:F,tint:CGColor,sock:CGColor?
    }
    func projectLeg(_ j:Int)->ProjectedLeg {
        let front=j>=2,dir:F=j%2==0 ? -1:1
        let far=unit(dir*a*1.5)
        let colorLeg=dir<0 ? leftLeg:rightLeg
        let paw=Paw.sample(j,m),base=m.footBase(j,paw),lock=m.paws[j].offset
        let action=m.strike(dir)
        let lift=front ? action.reach*(1-fold)*(1-held):0
        let arch=front ? action.arch*(1-fold)*(1-held):0
        let pivot=front ? chest:pelvis
        let shoulder=project(front ? 10:-12.1,5.7,dir*(front ? 5.5:6.2))
        let neutral=project(front ? 10.3:-12.6,front ? 4.05:4.45)
        let joint=pt(shoulder.x+pivot.x-neutral.x,shoulder.y+pivot.y-neutral.y)
        let tuckedJoint=pt(pivot.x+dir*(front ? 4.3:4.9),pivot.y+0.9)
        let leg=air.leg(j)
        let jointY=front ? pickup.chestY:pickup.hipY
        let p0=blend(blend(joint,tuckedJoint,seated),offset(leg.joint,jointY),held)
        let pawFold=front ? foreFold:rearFold
        let p=posePoint(p0,pivot,pt(pivot.x+dir*2.5,pivot.y+dir*1.1),pawFold)
        let foot=pt(base.x+lock.x,21.5+base.y+lock.y-paw.height)
        let sitX=front ? nest*7.1+dir*5.7 : -7.3*nest+dir*6.2
        let near=front && dir==nest
        let reachPhase=near ? mood.reach:mood.farReach
        let seatedReach=5.6*forward+(near ? 22.6:24.8)*reachPhase+3.2*mood.lean
        var sitting=pt(sitX+(front ? seatedReach*nest:0),front ? 22:21.6)
        let washing:F=near ? mood.paw:0
        if near {
            // Swing out past the whiskers, brush the temple, then
            // trace the round cheek back under the chin.
            let out=5.2*mood.sweep+3.7*sin(F.pi*mood.wipe)
            let wrist=11.7+1.4*mood.turnPaw+8.1*mood.wipe+out-1.35*mood.rub
            let pad=6.5+0.96*mood.lick-0.64*mood.turnPaw-22.0*mood.wipe-2.7*mood.rub
            sitting=blend(sitting,pt(wrist*nest,pad),washing)
            sitting.x+=nest*4.2*sin(F.pi*washing)
            let top=18.9+1.1*mood.bite-3.1*mood.pull
            sitting=blend(sitting,pt(nest*31.4,top),mood.pin)
            sitting.y-=5.9*sin(F.pi*mood.pin)
        }
        if front {sitting.y-=sin(F.pi*reachPhase)*(near ? 2.45:1.9)+(near ? 2.24:-0.65)*reachPhase}
        let tucked=front ? pt(8*nest+dir*3.8,19.5):pt(-10*nest+dir*4,17.7)
        let toeBase=blend(blend(foot,sitting,seated),tucked,front ? fold:s)
        let stamp=pt(15.4*a+dir*9.4*b,22+3.3*b-1.5*dir*a)
        let planted=blend(toeBase,stamp,lift)
        let stomp=pt(planted.x+arch*(1.7*a+dir*b),planted.y-13.4*arch)
        let footGrip=h.footGrip(front)
        let contactTime:F=front ? 0.125:0.17
        let reach=h.strength*ease(h.releaseAge/contactTime)*(1-ease((h.releaseAge-0.19)/0.14))
        let foldLeg=h.strength*sin(F.pi*unit(h.releaseAge/contactTime))
        var toe=blend(stomp,leg.toe,footGrip)
        toe.y += reach*paw.height-(front ? 2.6:9.5)*foldLeg
        toe.y=pickup.pawY(front,toe.y,stomp.y,held)
        toe.x += front ? (2.5*dir*b-2.4*a)*pickup.tuck:3.1*a*pickup.hindTuck
        if toss.tumbling || vault>0 {
            let reachX=along*(front ? 24+4*dir:-25+3*dir)+dir*abs(depth)*8.8
            let forward=pt(reachX,(front ? 8.5-11*depth:11.0+10*depth)-dir*3.2)
            let foldX=side*(front ? 8+3*dir : -3+3*dir)
            let folded=pt(foldX,(front ? 11.8:14.3)+dir*1.5+0.75*flex)
            toe=posePoint(toe,forward,folded,pawFold)
            if front {
                toe.x+=toss.brace*(2*side+1.1*dir)
                toe.y-=6.0*ball*(1-pawFold)
            }
        }
        if front && action.contact>0.005 {strikes.append((toe,action))}
        let heel=pt(toe.x-(front ? 1.4:1.05)*a,toe.y-0.5)
        let flex=front ? 1.9*pose.brace+5.3*arch:4.5*pose.coil
        let bend=(front ? -1.0:1.0)*(2.3+5.8*paw.curl+2.4*m.brake+flex)*(1-held)*(1-s)
        let curl=front ? -4.6*pickup.tuck:5.7*pickup.hindTuck
        let baseKnee=pt(mix(p.x,heel.x,0.40)+a*(bend+curl)+leg.knee*held,mix(p.y,heel.y,0.51)+b*bend*0.4)
        let elbowX=3.6+13.2*mood.wipe+5.8*mood.rub
        let wristBend=pt(elbowX*nest,19.4-8.5*mood.wipe-3.3*mood.sweep)
        let support=pt((near ? 19.5:16.8)*nest,near ? 17.8:23.0)
        let stretched=blend(baseKnee,support,front ? mood.stretch:0)
        let k=blend(stretched,wristBend,washing)
        let visibleArm=1-ease(0.55*dir*a+0.56*(1-b)-0.12)
        let freePaw=near ? max(mood.pin,0.94*mood.reach):0
        let palm=front ? max(held*visibleArm,arch*0.77,lift,foreFold,washing,freePaw):0
        let sock=design?.sock(j,far)
        if palm>0 {reaching.append((p,k,toe,palm,sock))}
        let start=strokes.count
        FurSegment.append(to:&strokes,p,k,heel,front ? 12.4:14.4,front ? 8.55:9.3,7.1)
        return ProjectedLeg(start:start,toe:toe,palm:palm,pressure:action.contact,far:far,tint:colorLeg,sock:sock)
    }
    let legs=(a<0 ? [0,2,1,3]:[1,3,0,2]).map(projectLeg)
    let back=2.35+hop-0.85*run-3.4*gather+1.4*s
    let axis=project(0,back+0.4*(hipLoad+chestLoad)-1.9*pose.settle,1.6*bank)
    let curveY=6.2-5.6*mood.raise+8.05*mood.stretch-1.65*mood.heave+3.5*mood.lean
    let seatedBack=blend(axis,pt((-2.6-0.9*mood.raise-1.4*mood.paw)*nest,curveY),seated)
    let arch=0.52*(pickup.hipY+pickup.chestY)-1.6*pickup.load
    let backPose=offset(blend(blend(seatedBack,pt(-4*nest,6.7-1.85*rise),s),air.spine,held),arch)
    let spine=posePoint(backPose,pt(0,-3.9),pt(-6*side,-9.2+1.35*flex))
    let trunk=strokes.count
    FurSegment.append(to:&strokes,pelvis,spine,chest,21.6+1.5*s-2.0*held+2.6*ball,19.15+1.25*s-1.7*held+5*ball-2.5*mood.stretch,22.15-3.9*fold-2.9*held-2.0*mood.stretch)
    let neck=pt(mix(chest.x,head.x,0.45),mix(chest.y,head.y,0.45))
    FurSegment.append(to:&strokes,chest,neck,head,22.1-4*s-1.95*mood.stretch,18.6,15.9)
    // AppKit can record commands in points. Map the desktop centre and
    // subpixel offset to the backing grid explicitly. Never cull rotated
    // poses, previews or drawings for which the final transform is unknown.
    let pixels=desktopPixels*size, pos=m.presented
    let grid=CGAffineTransform(a:pixels,b:0,c:0,d:pixels,
        tx:(pos.x-pos.x.rounded())*desktopPixels,ty:(pos.y.rounded()-pos.y)*desktopPixels)
    var pair=[CGPoint.zero,CGPoint.zero]
    for line in [true,false] {
        let rim:F=line ? 3.4:0
        func put(_ p:CGPoint,_ w:F,_ h:F,_ col:CGColor){oval(c,p.x,p.y,w+rim,h+rim,line ? outline:col)}
        let (hidden,tailMask)=desktopPixels>0 && !toss.tumbling ? OpaqueSpan.hidden(strokes,knots,wrap,rim,faceTransform,grid):(0,0)
        func paintArc(_ start:Int,_ col:CGColor,clip:CGMutablePath?=nil) {
            c.setStrokeColor(line ? outline:col)
            for j in start..<(start+steps) {
                let covered=hidden & (1 << j) != 0
                let part=strokes[j],width=part.width+rim
                if clip==nil {
                    if covered {continue}
                    pair[0]=part.start;pair[1]=part.end
                    c.setLineWidth(width);c.strokeLineSegments(between:pair)
                    continue
                }
                c.move(to:part.start);c.addLine(to:part.end)
                if let clip,let path=c.path {
                    clip.addPath(path.copy(strokingWithWidth:width,lineCap:.round,lineJoin:.round,miterLimit:1))
                }
                if covered {c.beginPath();continue}
                c.setLineWidth(width);c.strokePath()
            }
        }
        // Extra arcs can be translucent or lie in front of the body.
        func arc(_ p:CGPoint,_ q:CGPoint,_ r:CGPoint,_ u:F,_ v:F,_ w:F,_ col:CGColor) {
            let start=strokes.count
            FurSegment.append(to:&strokes,p,q,r,u,v,w)
            paintArc(start,col)
            strokes.removeLast(steps)
        }
        func plume(_ tint:CGColor=fur,foreground:Bool=false,skip:UInt64=0) {
            let solid=line || classic
            if solid {c.setStrokeColor(line ? outline:tint)}
            for j in 1..<knots.count where skip & (1 << j) == 0 {
                let t=(F(j)-0.5)/F(knots.count-1)
                pair[0]=knots[j-1];pair[1]=knots[j]
                if foreground {c.setAlpha(ease((t-0.10)/0.41))}
                if !solid {c.setStrokeColor(coat.tailColor(t,tint))}
                c.setLineWidth(6+1.55*wrap-3.48*t*t+rim);c.strokeLineSegments(between:pair)
            }
        }
        plume(skip:tailMask)
        drawSnack(c,mood,nest,mouth,line)
        for leg in legs {
            if leg.palm>0 {put(leg.toe,8.5+2.3*leg.pressure,6.7-0.8*leg.pressure,leg.tint)}
            let clip = !line && leg.sock != nil ? CGMutablePath() : nil
            paintArc(leg.start,leg.tint,clip:clip)
            put(leg.toe,mix(8.2+1.3*turn-1.45*leg.far,8.1,held),6.55-0.7*leg.far*(1-held),
                leg.sock ?? (coat == .ginger ? FurColors.cream:leg.tint))
            if let clip, let tone=leg.sock {design?.cuff(c,clip,leg.toe,tone)}
        }
        let torso = !line && !classic ? CGMutablePath():nil
        paintArc(trunk,body,clip:torso)
        paintArc(trunk+steps,body,clip:torso)
        if let torso, let design {
            design.flank(c,clip:torso,hip:pelvis,chest:chest,sit:seated)
        } else if let torso {
            coat.flank(c,clip:torso,hip:pelvis,spine:spine,chest:chest,head:head,root:root)
        }
        // The fold at the nape converges at the pointer, behind the lowered head.
        if held>0 {
            let tension=held+(1-held)*0.54*pickup.pull
            func foldPoint(_ p:CGPoint)->CGPoint {blend(chest,p,tension)}
            let nape=foldPoint(SuspendedPose.grip)
            let slope=foldPoint(air.nape(17,-2.5*a))
            arc(chest,slope,nape,17*held,14*held,3.5*held,body)
            if !line {
                c.saveGState();c.setAlpha(held)
                for d:F in [-1,1] {
                    c.move(to:foldPoint(air.nape(2.6)))
                    c.addQuadCurve(to:foldPoint(air.nape(14,d*2.7)),control:foldPoint(air.nape(7,d*0.6)))
                    stroke(c,color(classic ? 0x4a4651:0x897370),0.68)
                }
                c.restoreGState()
            }
        }
        // Use the same wrist and toe marks on both sides of the face mask.
        // The pad turns as it comes around the outside of the whiskers.
        func frontPad(_ toe:CGPoint,_ sock:CGColor?) {
            let turn=mood.wipe
            c.saveGState()
            c.translateBy(x:toe.x,y:toe.y)
            c.rotate(by:-nest*(0.64*mood.rub+0.26*turn))
            let shade=(32+9*turn)/255
            let tint=classic ? CGColor(srgbRed:shade,green:shade,blue:shade+10/255,alpha:1)
                : (coat == .ginger ? FurColors.cream:fur)
            put(.zero,8.6-0.7*turn,6.8+0.35*turn,sock ?? tint)
            let side=1-2*ease((turn+0.38*mood.sweep)/0.66)
            for j:F in [-1,1] {
                c.move(to:pt(1.3*j,2.6*side))
                c.addLine(to:pt(1.2*j,side))
                let nail=turn==0 ? color(0x53505b):color(0x6e6b7a,0.71+0.26*turn)
                stroke(c,classic ? nail:color(0x806d75),0.54+0.07*turn)
            }
            c.restoreGState()
        }
        for (p,k,toe,lift,sock) in reaching where !line {
            c.saveGState()
            if lift<1 {
                c.setAlpha(ease(lift))
                // Isolate just the curved foreleg instead of the whole panel.
                let x=min(p.x,k.x,toe.x), y=min(p.y,k.y,toe.y)
                let box=CGRect(x:x-7,y:y-7,width:max(p.x,k.x,toe.x)-x+14,height:max(p.y,k.y,toe.y)-y+14)
                c.beginTransparencyLayer(in:box,auxiliaryInfo:nil)
            }
            arc(p,k,toe,9.7,7.1,6.45,reachingFur)
            frontPad(toe,sock)
            if lift<1 {c.endTransparencyLayer()}
            c.restoreGState()
        }
        // As the paw lets go, the fish passes in front of the paw and
        // behind the muzzle. Keep the same geometry through the handoff.
        if !line && mood.pull>0 && mood.food>0 {
            c.saveGState()
            c.setAlpha(ease(mood.pull/0.24))
            c.beginTransparencyLayer(auxiliaryInfo:nil)
            drawSnack(c,mood,nest,mouth,false)
            c.endTransparencyLayer();c.restoreGState()
        }
        c.saveGState();c.concatenate(faceTransform)
        let a=faceSin,b=faceCos
        for dir:F in [-1,1] {
            c.saveGState();c.scaleBy(x:dir,y:1)
            c.translateBy(x:9-(7.42-2.6*held)*a*a,y:-6.7+dir*a*0.55)
            let listen=dir==m.life.earSide ? 0.37*mood.twitch:0
            let twitch=(dir==nest ? flutter*0.25:0)+listen-0.21*mood.perk+0.19*mood.yawn
            let earTilt=(dir>0 ? 0.2:0.02)+0.19*run+0.06*chin+twitch+0.19*mood.stretch+(dir==nest ? 0.53*mood.earPress:0)
            let wind=0.17*h.stretch+dir*(0.23*h.flutter+0.26*h.angle)
            let droop=0.79+0.09*dir+wind+0.03*sin(m.clock*3.8+dir)
            let free=mix(earTilt-dir*0.11*m.bank+0.075*stretch-0.10*springBack,droop,held)
            c.rotate(by:mix(free,0.58+dir*0.09,headFold)+0.15*pickup.pull-0.072*pickup.settle+leap*0.26)
            if headFold>0 {c.scaleBy(x:1-0.16*headFold,y:1-0.38*headFold)}
            c.move(to:pt(-7,0));c.addQuadCurve(to:pt(3.3,-15.1),control:pt(-0.1,-14.8))
            c.addCurve(to:pt(5.45,7),control1:pt(5.9,-15.5),control2:pt(6,-1))
            c.closePath()
            let outer=patched ? (coat == .calico && dir>0 ? FurColors.marmalade:paint.marking):fur
            let ear=(dir>0 ? design?.right:design?.left) ?? outer
            let inner=(dir>0 ? design?.innerRight:design?.innerLeft) ?? paint.innerEar
            c.setFillColor(line ? outline:ear)
            if line {c.setStrokeColor(outline);c.setLineWidth(rim);c.drawPath(using:.fillStroke)}
            else {
                c.fillPath()
                fillPath(c,[pt(-3,-2),pt(3,-10.1),pt(4,1.6)],inner.copy(alpha:max(0,(0.55+0.4*b)*(1-held*ease(-b*1.3))))!)
            }
            c.restoreGState()
        }
        if mood.jaw>0 {put(pt(11.9*a,8.2+3.65*mood.jaw),11.7*mood.jaw,9.4*mood.jaw,fur)}
        if nibble>0.001 {
            put(pt(lips.x*0.93,lips.y-1.68+4.2*nibble),8.65,5.4+1.05*nibble,fur)
        }
        put(.zero,30.8,26.1,fur)
        if !line {
            oval(c,0,1.35,30.65,23.9,body)
            if let design {design.mask(c,side:a,front:b,y:faceY)}
            else {coat.mask(c,side:a,front:b)}
            if held>0 && b<0 {
                c.saveGState(); c.setAlpha(held*ease(-b))
                // From behind, a nape crease and a rounded crown replace the muzzle.
                c.move(to:pt(-10.5,7.6))
                c.addQuadCurve(to:pt(10.5,7.6),control:pt(0,15))
                stroke(c,color(classic ? 0x282730:0x83767a),0.83)
                c.restoreGState()
            }
            c.setAlpha(ease((b+0.38)*2))
            c.move(to:pt(-12.8,7))
            c.addCurve(to:pt(12.8,7),control1:pt(-9.2,14.8),control2:pt(9.2,14.8))
            stroke(c,classic ? color(0x2c2a34,0.83):color(0x674750,0.35),0.47)
            c.saveGState()
            c.addEllipse(in:CGRect(x:-15.4,y:-13,width:30.8,height:26));c.clip()
            c.translateBy(x:0,y:faceY)
            for dir:F in [-1,1] {
                let x=dir*6.4*b+(8.4+2.2*a*a)*a
                let f=b*0.89-dir*a*0.46
                let w=7.9*(0.56+0.44*ease((f+0.1)*1.05))
                let visible=ease((f+0.15)*2.3)*(1-held*ease((-b-0.27)/0.21))
                guard visible>0 else {continue}
                let lead=0.92*h.gaze.x+0.26*a
                let towardPaw=0.67*mood.pin+0.40*mood.paw
                let attention=0.62*mood.look*aim+0.55*mood.notice*tanh(m.intent.x/240)+towardPaw*nest
                let pupil=mix(0.60*a+0.85*m.glance*b+attention*b,lead,held)
                let liftEyes=0.78*mood.look*gazeLift+0.57*mood.notice*tanh(m.intent.y/240)
                let eyeY=held*(-0.37-0.70*h.gaze.y)-liftEyes+towardPaw
                let shut=ease((closed-0.685)/0.165)
                if shut<1 {
                    c.saveGState();c.setAlpha(visible*(1-shut))
                    c.translateBy(x:x,y:0.75*closed);c.scaleBy(x:1,y:(1-closed*0.92)*(1-0.08*hit))
                    oval(c,0,0,w,8.3,color(classic ? 0xbf8743:0x714526));oval(c,0,0.24,w-0.5,7.55,eye)
                    oval(c,pupil,0.32*b+eyeY,w*(0.64+0.09*held),6.7,CatInk.pupil)
                    oval(c,-1.04+pupil,-1.96+eyeY,1.6,1.6,white)
                    c.restoreGState()
                }
                if shut>0 {
                    c.setAlpha(visible*shut)
                    c.move(to:pt(x-2.8,0));c.addQuadCurve(to:pt(x+2.8,0),control:pt(x,2.05))
                    stroke(c,color(lightFace ? 0x603c2e:0xf1c986),1.05)
                }
            }
            if b > -0.15 {
                c.setAlpha(ease((b+0.15)*3));c.translateBy(x:11.9*a,y:0)
                fillPath(c,[pt(-1.65,3.9),pt(1.65,3.9),pt(0,5.5)],color(classic ? 0x554f59:(coat == .blue ? 0x513f50:0x9e5754)))
                for dir:F in [-1,1] {for j:F in [0,1] {
                    c.move(to:pt(dir*7.5,4.45+j*1.4));c.addLine(to:pt(dir*13.7,3.5+j*3.4));stroke(c,CatInk.whisker,0.42)
                }}
            }
            c.restoreGState()
            // The tongue and yawning jaw extend below the circular face mask.
            c.translateBy(x:lips.x,y:lips.y)
            if mood.jaw>0.001 {
                let g=mood.jaw
                oval(c,0,4.2*g,8.6*g,9.3*g,color(0x773e4c))
                oval(c,0,4.2*g,7.3*g,8.1*g,color(0x361c30))
                oval(c,0,6.7*g,5.35*g,2.85*g,color(0xe78d91))
                for dir:F in [-1,1] {
                    fillPath(c,[pt(dir*3.5*g,1.65*g),pt(dir*1.55*g,0.9*g),pt(dir*2.55*g,3.22*g)],white)
                }
            }
            if nibble>0.001 {
                oval(c,0,1.35+nibble,5.7,4.15*nibble,color(0x783d47))
                oval(c,0,1.3+nibble,4.8,3.8*nibble,color(0x341e2b))
                oval(c,0,1.34+2.2*nibble,3.6,1.35*nibble,color(0xee928b))
            }
            if mood.lick>0.001 {
                // The base stays at the mouth while the tip combs the fur.
                let g=mood.lick
                let padX=nest*(1.65*g+1.35*mood.brush+0.96*mood.turnPaw*g)
                let end=pt(padX,5.04*g)
                c.move(to:pt(0,0))
                c.addQuadCurve(to:end,control:pt(nest*3.05*g,2.35*g))
                stroke(c,CatInk.pink,3.65*sqrt(g))
                oval(c,end.x+0.38,end.y-0.41*g,1.2*g,1.32*g,CatInk.shine)
            } else if mood.lips>0.001 {
                let tongue=mood.lips
                c.rotate(by:-nest*0.54*tongue)
                oval(c,0,2.38*tongue,4.15*tongue,5.75*tongue,CatInk.pink)
                oval(c,0.57,3.18*tongue,1.4*tongue,2.0*tongue,CatInk.shine)
            }
        }
        c.restoreGState()
        // During a face wash the same wrist passes in front of the cheek.
        if !line && mood.wipe>0, let (p,k,toe,_,sock) = reaching.last {
            c.saveGState()
            c.setAlpha(ease(mood.wipe/0.32))
            c.beginTransparencyLayer(auxiliaryInfo:nil)
            arc(p,k,toe,9.7,7.1,6.45,reachingFur)
            frontPad(toe,sock)
            c.endTransparencyLayer();c.restoreGState()
        }
        func beginTailLayer() {
            // The widest tail stroke and the hip ellipse share this layer.
            // Use the actual knot extrema so the tip can swing freely.
            var x=pelvis.x-12,y=pelvis.y-12,x2=pelvis.x+12,y2=pelvis.y+12
            for p in knots {
                x=min(x,p.x-6);x2=max(x2,p.x+6)
                y=min(y,p.y-6);y2=max(y2,p.y+6)
            }
            c.beginTransparencyLayer(in:CGRect(x:x,y:y,width:x2-x,height:y2-y),auxiliaryInfo:nil)
        }
        if !line && cos(m.yaw)<0 && held<1 && ball<1 && seated<1 {
            c.saveGState()
            c.setAlpha(ease(-cos(m.yaw)*1.35)*(1-seated)*(1-held)*(1-max(leap,ball)))
            beginTailLayer()
            if classic {put(pelvis,21.6,21.6-4*s,fur)}
            plume()
            c.endTransparencyLayer()
            c.restoreGState()
        }
        if !line && held>0 && air.front<0 {
            c.saveGState(); c.setAlpha(held*ease(-air.front*1.25))
            beginTailLayer()
            if classic {put(pelvis,19.3,19.5,fur)}
            plume(classic ? CatInk.rearTail:fur)
            c.endTransparencyLayer(); c.restoreGState()
        }
        if !line && wrap>0 {
            c.saveGState();c.setAlpha(ease((wrap-0.42)/0.58))
            beginTailLayer()
            plume(classic ? CatInk.tip:fur,foreground:true)
            c.endTransparencyLayer();c.restoreGState()
        }
    }
    // The impact sits at floor level, beneath the toes.
    for (toe,action) in strikes {
        let out=ease((action.age-0.096)/0.135)
        c.setAlpha(action.contact*(1-fold)*(1-held))
        for sign:F in [-1,1] {
            for i:F in [0,1] {
                let x=toe.x+sign*(5.4+3.0*out),y=toe.y+2.3-i*1.8
                let ray=[pt(x,y),pt(x+sign*(5.7+out-1.9*i),y-3.8*i)]
                c.addLines(between:ray);stroke(c,white,3.45)
                c.addLines(between:ray);stroke(c,color(0xe5992a),1.7)
            }
        }
    }
    if dream>0 {
        for i in 0...2 {
            let q=(doze+F(i)/3).truncatingRemainder(dividingBy:1)
            let x = -nest*(5.4+8*q)-2.4+1.1*sin(q*tau), y = -9-26*q
            let w=4.6+2.7*q
            c.setAlpha(dream*ease(q/0.18)*(1-ease((q-0.7)/0.30)))
            let p=[pt(x,y),pt(x+w,y-1),pt(x+1,y+w),pt(x+w+1,y+w-1)]
            c.addLines(between:p);stroke(c,white,3.7); c.addLines(between:p);stroke(c,ink,1.65)
        }
    }
}
