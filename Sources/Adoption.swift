// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit
import QuartzCore
import CoreText

// The drawing origin is the centre of the sill. Keep a single continuous
// skeleton when the portrait leaves the window and changes to desktop scale.
struct AdoptionJump {
    static let duration:F = 0.76
    let side:F, end:CGPoint, scale:F, height:F
    init(anchor:CGPoint, mouse:CGPoint, screen:CGRect, scale:F) {
        let room=screen.insetBy(dx:58*scale,dy:54*scale)
        self.scale=scale
        let right=room.maxX-anchor.x, left=anchor.x-room.minX
        let preferLeft=mouse.x < anchor.x-45
        side=(preferLeft ? left>=250 || left>right : right<250 && left>right) ? -1:1
        let landingX=max(room.minX,min(room.maxX,anchor.x+306*side))
        let landingY=max(room.minY,min(room.maxY,anchor.y-152))
        end=pt(landingX-anchor.x,anchor.y-landingY)
        height=max(0,min(116,screen.maxY-anchor.y-126))
    }
    // u is normalized flight time. x decelerates as paws approach the ground.
    func point(_ u:F)->CGPoint {
        let t=unit(u), crest:F=0.43
        let x=0.90*ease(t)+0.10*t*t
        let down=unit((t-crest)/(1-crest))
        // Feet meet the ground with some velocity left for the landing springs.
        let y = -height*ease(t/crest)+(end.y+height)*(0.79*ease(down)+0.21*down*down)
        return pt(end.x*x,y)
    }
    func pose(_ u:F)->Motion {
        var m=Motion()
        m.sit=1-ease(u/0.38)
        m.napSide=side;m.napLook = -0.20*side
        m.heading=side*1.50
        m.yaw=side*mix(0.92,1.50,ease(u/0.38))
        m.clock=u*Self.duration
        m.carry.strength=0.92*ease((u-0.92)/0.08)
        m.carry.releaseAge=0.105
        return still(m)
    }
    func landed(anchor:CGPoint,mouse:CGPoint,mode:FollowMode)->Motion {
        var m=pose(1)
        m.mode=mode;m.ready=true
        m.pos=pt(anchor.x+end.x,anchor.y-end.y);m.presented=m.pos
        m.last=mouse;m.steerOrigin=mouse;m.restOrigin=mouse
        // Let the existing set-down and pivot logic carry the weight forward
        // instead of resetting at the cursor or teleporting at the next tick.
        m.release.active=true;m.release.age=0.125
        m.release.origin=m.pos;m.release.contact=m.pos;m.release.end=m.pos
        return m
    }
}

enum WelcomeArt {
    typealias G = CGContext
    static let dark=0x19191c, muted=0x66656b

    static func at(_ c:G,_ x:F,_ y:F,_ z:F=1,_ angle:F=0,_ draw:()->Void) {
        c.saveGState()
        c.translateBy(x:x,y:y);c.scaleBy(x:z,y:z);c.rotate(by:angle)
        draw();c.restoreGState()
    }
    static func textLine(_ c:G,_ s:String,_ x:F,_ y:F,_ size:F,_ hex:Int,_ w:String="Medium",_ align:F=0.5) {
        let name="PingFangSC-"+w
        let f=CTFontCreateWithName(name as CFString,size,nil)
        let line=CTLineCreateWithAttributedString(NSAttributedString(string:s,attributes:[.font:f,.foregroundColor:color(hex)]))
        at(c,x,y) {
            c.scaleBy(x:1,y:-1);c.textMatrix = .identity
            c.textPosition=pt(-F(CTLineGetTypographicBounds(line,nil,nil,nil))*align,-size*0.32)
            CTLineDraw(line,c)
        }
    }
    static func rect(_ x:F,_ y:F,_ w:F,_ h:F,_ r:F=0)->CGPath {
        CGPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerWidth:r,cornerHeight:r,transform:nil)
    }
    static func patch(_ c:G,_ p:CGPath,_ col:CGColor) {
        c.addPath(p);c.setFillColor(col);c.fillPath()
    }
    static func outline(_ c:G,_ p:CGPath,_ col:CGColor,_ width:F) {
        c.addPath(p);stroke(c,col,width)
    }
    static func clipTo(_ c:G,_ p:CGPath,_ draw:()->Void) {
        c.saveGState();c.addPath(p);c.clip();draw();c.restoreGState()
    }
    static func line(_ c:G,_ x:F,_ y:F,_ a:F,_ b:F,_ col:CGColor,_ width:F) {
        c.move(to:pt(x,y));c.addLine(to:pt(a,b));stroke(c,col,width)
    }
    static func wash(_ c:G,_ a:CGPoint,_ b:CGPoint,_ cols:[Int]) {
        let g=CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB)!,colors:cols.map{color($0)} as CFArray,locations:nil)!
        c.drawLinearGradient(g,start:a,end:b,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
    }
    static func shadow(_ c:G,_ dy:F,_ blur:F,_ alpha:F,_ draw:()->Void) {
        c.saveGState()
        let z=hypot(c.ctm.a,c.ctm.b)
        c.setShadow(offset:CGSize(width:0,height:-dy*z),blur:blur*z,color:color(0x1b2334,alpha))
        draw();c.restoreGState()
    }
    static func paw(_ c:G,_ x:F,_ y:F,_ size:F,_ col:CGColor,_ angle:F=0) {
        at(c,x,y,size/60,angle) {
            for d:F in [-1,1] {
                at(c,8.7*d,-18,1,d*0.17){oval(c,0,0,13.8,18.8,col)}
                at(c,23.1*d,-5.8,1,d*0.50){oval(c,0,0,12.8,16.8,col)}
            }
            c.move(to:pt(0,-4.8))
            c.addCurve(to:pt(21,17.8),control1:pt(10,-4.8),control2:pt(21,11))
            c.addCurve(to:pt(0,24.6),control1:pt(21,31),control2:pt(8,24.6))
            c.addCurve(to:pt(-21,17.8),control1:pt(-8,24.6),control2:pt(-21,31))
            c.addCurve(to:pt(0,-4.8),control1:pt(-21,11),control2:pt(-10,-4.8))
            c.setFillColor(col);c.fillPath()
        }
    }
    static func seatedPose(_ gaze:F=0.02)->Motion {
        var m=Motion()
        m.sit=1;m.napSide=1;m.napLook=gaze;m.yaw=0.92
        return m
    }
    static func spark(_ c:G,_ x:F,_ y:F,_ r:F,_ col:CGColor) {
        at(c,x,y,r) {
            c.move(to:pt(0,-1.25))
            c.addQuadCurve(to:pt(1,0),control:pt(0.12,-0.12))
            c.addQuadCurve(to:pt(0,1.25),control:pt(0.12,0.12))
            c.addQuadCurve(to:pt(-1,0),control:pt(-0.12,0.12))
            c.addQuadCurve(to:pt(0,-1.25),control:pt(-0.12,-0.12))
            c.setFillColor(col);c.fillPath()
        }
    }

    static func paws(_ c:G,_ coat:Coat,_ left:F,_ right:F) {
        for d:F in [-1,1] {
            let factor=d<0 ? left:right
            guard factor>0.01 else {continue}
            at(c,d*(45+8*factor),1-9*(1-factor),3.88*(0.71+0.29*factor),d*0.07) {
                c.setAlpha(factor);c.beginTransparencyLayer(auxiliaryInfo:nil)
                let p=rect(-4.9,-3.1,9.8,6.6,3.1)
                shadow(c,0.6,0.9,0.14) {outline(c,p,coat.paint.line,1.25)}
                patch(c,p,coat == .ginger ? FurColors.cream:coat.paint.body)
                for u:F in [-1,1] {
                    line(c,u*1.45,1.55,u*1.50,3.25,
                         (coat == .black || coat == .blue) ? color(0xffffff,0.27):color(0x60493c,0.32),0.34)
                }
                c.endTransparencyLayer()
            }
        }
    }
    static func peek(_ c:G,_ coat:Coat,_ elapsed:F,_ gaze:F,_ nod:F,_ load:F) {
        let rise=84*ease(elapsed/0.42)+50*ease((elapsed-0.32)/0.47)
        let rebound=6*sin(F.pi*ease((elapsed-0.66)/0.38))
        let y=134-rise-rebound+nod*5+load*12
        var m=seatedPose(-0.2+gaze*0.30)
        m.clock=elapsed
        let blink=elapsed.truncatingRemainder(dividingBy:4.3)
        m.eyelids=max(ease(1-abs(blink-1.68)/0.103),nod*0.38)*(1-load)
        clipTo(c,rect(-190,-208,380,208)) {
            at(c,4*gaze,-10.9*3.88+y,3.88,-0.068+gaze*0.07) {
                c.translateBy(x:-6.9,y:13.65)
                drawCat(c,m,1,coat:coat)
            }
        }
        paws(c,coat,ease((elapsed-0.24)/0.19),ease((elapsed-0.33)/0.19))
    }
    static func leap(_ c:G,_ coat:Coat,_ jump:AdoptionJump,_ u:F) {
        let d=jump.point(u)
        let z=mix(3.88,jump.scale,ease(u/0.83))
        let stand=ease(u/0.38)
        let angle=mix(-0.068,-jump.side*0.24,ease(u/0.31))*(1-ease((u-0.29)/0.42))
            + jump.side*0.14*sin(F.pi*ease((u-0.52)/0.45))
        let reach=ease((u-0.085)/0.32)*(1-ease((u-0.61)/0.38))
        let mask=180*ease((u-0.38)/0.19)
        clipTo(c,rect(-640,-460,1280,460+mask+max(0,d.y))) {
            at(c,d.x,d.y+(12-10.9*z)*(1-stand),z,angle) {
                c.translateBy(x:-jump.side*6.9*(1-stand),y:13.65*(1-stand))
                drawCat(c,jump.pose(u),1,coat:coat,vault:reach,groundShadow:ease((u-0.91)/0.09))
            }
        }
        paws(c,coat,1-ease((u-0.036)/0.10),1-ease((u-0.060)/0.10))
    }
    static func face(_ c:G,_ coat:Coat,_ on:Bool,_ pressed:Bool) {
        let key=color(dark)
        let p=rect(-23,-23,46,46,23)
        if on {outline(c,rect(-26,-26,52,52,26),key,2)}
        clipTo(c,p) {
            patch(c,p,color(on ? 0xffe7ae:0xf1f1f2))
            at(c,0,6,0.99){
                c.translateBy(x:-6.9,y:13.65)
                drawCat(c,seatedPose(-0.2),1,coat:coat)
            }
            if pressed {patch(c,p,color(0x19191c,0.14))}
        }
        if on {
            oval(c,19,18,18,18,color(0xffffff));oval(c,19,18,15,15,key)
            c.addLines(between:[pt(15.6,18),pt(17.9,20.35),pt(22.7,15.65)])
            stroke(c,color(0xffffff),1.6)
        }
        textLine(c,coat.title,0,41,12.5,on ? dark:muted,on ? "Semibold":"Medium")
    }
}

private class FlippedSheet:NSView {
    override var isFlipped:Bool {true}
}
private final class WelcomeSurface:FlippedSheet {
    override var acceptsFirstResponder:Bool {true}
    override var isOpaque:Bool {true}
    override func draw(_ dirtyRect:NSRect) {
        NSColor.white.setFill();dirtyRect.fill()
    }
}
private final class WelcomeHeader:FlippedSheet {
    var coat:Coat = .black
    var age:F=0,gaze:F=0,nod:F=0,load:F=0
    var departed=false
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        c.setLineCap(.round);c.setLineJoin(.round)
        WelcomeArt.clipTo(c,WelcomeArt.rect(0,0,440,238)) {
            WelcomeArt.wash(c,pt(0,0),pt(0,238),[0xf9f9f7,0xf2f1ed])
        }
        // Centre the paw and the wordmark as a pair.
        let font=CTFontCreateWithName("PingFangSC-Semibold" as CFString,13,nil)
        let word=CTLineCreateWithAttributedString(NSAttributedString(string:Brand.name,attributes:[.font:font]))
        let left=bounds.midX-(F(CTLineGetTypographicBounds(word,nil,nil,nil))+20)/2
        WelcomeArt.paw(c,left+7,20,14,color(WelcomeArt.dark))
        WelcomeArt.textLine(c,Brand.name,left+20,20,13,WelcomeArt.dark,"Semibold",0)
        let hello=ease((age-0.57)/0.29)
        func caption(_ s:String,_ opacity:F,_ dy:F) {
            guard opacity>0 else {return}
            c.saveGState();c.setAlpha(opacity)
            WelcomeArt.textLine(c,s,226,76+dy,26,WelcomeArt.dark,"Semibold")
            c.restoreGState()
        }
        caption("你好呀。",1-hello,-8*hello)
        caption(departed ? "出发啦！":"我可以跟着你吗？",hello,7*(1-hello))
        WelcomeArt.line(c,0,238,440,238,color(0x38312a,0.10),1)
        guard !departed else {return}
        WelcomeArt.at(c,220,238) {WelcomeArt.peek(c,coat,age,gaze,nod,load)}
        let gold=color(0xefae37,hello*(1-load))
        WelcomeArt.line(c,294,125,301,110,gold,3.7)
        WelcomeArt.line(c,304,134,318,126,gold,3.7)
        WelcomeArt.spark(c,116,190,8+nod*2,gold)
        WelcomeArt.spark(c,131,172,4,gold)
    }
}

private final class WelcomeButton:NSButton {
    let coat:Coat?
    override var isFlipped:Bool {true}
    init(_ coat:Coat?,_ frame:NSRect) {
        self.coat=coat
        super.init(frame:frame)
        isBordered=false;setButtonType(.momentaryChange)
        focusRingType = .exterior
        title=coat?.title ?? "领养它"
        setAccessibilityLabel(title)
    }
    required init?(coder:NSCoder) {fatalError()}
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        c.setLineCap(.round);c.setLineJoin(.round)
        if let coat {
            WelcomeArt.at(c,bounds.midX,30) { WelcomeArt.face(c,coat,state == .on,isHighlighted) }
        } else {
            let hex=isEnabled ? (isHighlighted ? 0x424247:0x19191c):0xb1b1b6
            WelcomeArt.patch(c,WelcomeArt.rect(0,0,bounds.width,bounds.height,13),color(hex))
            WelcomeArt.paw(c,159,23,18,color(0xffffff),-0.2)
            WelcomeArt.textLine(c,title,202,23,16,0xffffff,"Semibold")
        }
    }
}

private final class WelcomeForm:FlippedSheet {
    var count=PetName.fallback.count
    var editing=false
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let invalid=count>PetName.limit
        WelcomeArt.textLine(c,"选个花色",31,13,14,WelcomeArt.dark,"Semibold",0)
        WelcomeArt.textLine(c,"给它取个名字",31,142,14,WelcomeArt.dark,"Semibold",0)
        if invalid {
            WelcomeArt.textLine(c,"最多 \(PetName.limit) 个字",409,142,12.5,0xac3029,"Medium",1)
        }
        let p=WelcomeArt.rect(31,161,378,42,11)
        WelcomeArt.outline(c,p,color(invalid ? 0xac3029:editing ? 0x67676b:0xd6d6d7),editing ? 1.6:1.1)
        WelcomeArt.textLine(c,"\(count) / \(PetName.limit)",394,182,12.5,invalid ? 0xac3029:WelcomeArt.muted,"Regular",1)
    }
}

private final class LeapLayer:FlippedSheet {
    var jump:AdoptionJump!
    var origin=CGPoint.zero
    var coat:Coat = .black
    var progress:F=0
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        c.clear(bounds)
        WelcomeArt.at(c,origin.x,origin.y) {WelcomeArt.leap(c,coat,jump,progress)}
    }
}


// Only the confirm action commits a draft. A preview can be dismissed without
// changing the cat, follow mode, size, visibility or scroll behaviour.
final class Adoption:NSWindowController,NSWindowDelegate,NSTextFieldDelegate {
    private weak var app:Companion?
    private let surface=WelcomeSurface(frame:NSRect(x:0,y:0,width:440,height:552))
    private let header=WelcomeHeader(frame:NSRect(x:0,y:0,width:440,height:258))
    private let form=WelcomeForm(frame:NSRect(x:0,y:258,width:440,height:294))
    private let name=NameField(frame:NSRect(x:44,y:170,width:284,height:25))
    private let confirm=WelcomeButton(nil,NSRect(x:31,y:222,width:378,height:46))
    private var swatches=[WelcomeButton]()
    private var display:CADisplayLink?
    private var last:F=0, age:F=0, changed:F = -2
    private var flight:NSPanel?
    private let flyer=LeapLayer(frame:.zero)
    private var anchor=CGPoint.zero
    private var departure:F?
    private var previousPaint:F = -1
    private var finished=false
    private var compact=false
    private var reduced:Bool {NSWorkspace.shared.accessibilityDisplayShouldReduceMotion}
    private static let loadTime:F=0.175
    private static let full:F=1.16
    let first:Bool
    let wasHidden:Bool

    init(_ owner:Companion,first:Bool) {
        app=owner;self.first=first;wasHidden = !first && !owner.panel.isVisible
        let w=NSWindow(contentRect:surface.bounds,styleMask:[.titled,.closable,.fullSizeContentView],
                       backing:.buffered,defer:false)
        super.init(window:w)
        w.title=Brand.name+" · 领养小猫"
        w.titleVisibility = .hidden;w.titlebarAppearsTransparent=true;w.titlebarSeparatorStyle = .none
        w.isReleasedWhenClosed=false;w.isMovableByWindowBackground=true
        w.collectionBehavior=[.moveToActiveSpace,.fullScreenAuxiliary]
        w.appearance=NSAppearance(named:.aqua);w.backgroundColor = .white
        w.contentView=surface;w.delegate=self
        surface.autoresizesSubviews=false
        surface.addSubview(header);surface.addSubview(form)
        form.autoresizesSubviews=false
        for (i,coat) in Coat.allCases.enumerated() {
            let button=WelcomeButton(coat,NSRect(x:25+65.6*F(i),y:34,width:62,height:84))
            button.target=self;button.action=#selector(pick(_:))
            swatches.append(button);form.addSubview(button)
        }
        name.font = .systemFont(ofSize:16,weight:.medium)
        name.usesSingleLineMode=true;name.isBordered=false;name.drawsBackground=false
        name.focusRingType = .none;name.placeholderString=PetName.fallback
        name.stringValue=owner.petName;name.delegate=self
        name.setAccessibilityLabel("猫咪的名字，最多十二个字")
        name.toolTip="留空时使用「小爪」"
        form.addSubview(name)
        confirm.target=self;confirm.action=#selector(accept)
        confirm.keyEquivalent="\r"
        form.addSubview(confirm)
        w.initialFirstResponder=surface
        select(owner.canvas.coat)
        reflectName()
        w.center()
    }
    required init?(coder:NSCoder) {fatalError()}
    func present() {
        guard let w=window,departure==nil else {return}
        if display==nil {
            let screen=w.screen ?? NSScreen.main
            if reduced || (screen?.visibleFrame.height ?? 800)<560 {age=Self.full}
            compact=age<Self.full
            paintIntro()
            display=screen?.displayLink(target:self,selector:#selector(tick))
            display?.add(to:.main,forMode:.common)
            if display==nil {age=Self.full;paintIntro()}
        }
        if app?.check != true {NSApp.activate()}
        w.makeKeyAndOrderFront(nil)
    }
    private func select(_ coat:Coat) {
        header.coat=coat;header.needsDisplay=true
        for swatch in swatches {
            let on=swatch.coat==coat
            swatch.state=on ? .on:.off
            swatch.setAccessibilityValue(on ? "已选择":"未选择")
            swatch.needsDisplay=true
        }
    }
    @objc private func pick(_ button:WelcomeButton) {
        guard departure==nil,let coat=button.coat else {return}
        select(coat);changed=age
    }
    private func reflectName() {
        let input=name.stringValue
        form.count=input.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty ? 0:PetName.normalized(input).count
        confirm.isEnabled=form.count<=PetName.limit && departure==nil
        confirm.needsDisplay=true;form.needsDisplay=true
    }
    func controlTextDidChange(_ note:Notification) {reflectName()}
    func controlTextDidBeginEditing(_ note:Notification) {form.editing=true;reflectName()}
    func controlTextDidEndEditing(_ note:Notification) {form.editing=false;reflectName()}
    func control(_ control:NSControl,textView:NSTextView,doCommandBy action:Selector)->Bool {
        guard !textView.hasMarkedText() else {return false}
        if action == #selector(NSResponder.insertNewline(_:)) {accept();return true}
        if action == #selector(NSResponder.cancelOperation(_:)) {window?.performClose(nil);return true}
        return false
    }
    override func cancelOperation(_ sender:Any?) {window?.performClose(sender)}
    override func keyDown(with event:NSEvent) {
        if event.keyCode==53 {window?.performClose(nil)}
        else {super.keyDown(with:event)}
    }
    private func paintIntro() {
        guard let w=window else {return}
        let expand=ease((age-0.64)/0.52)
        let height=round(mix(270,552,expand))
        if compact && w.frame.height != height {
            var f=w.frame
            f.origin.y += (f.height-height)/2;f.size.height=height
            if let screen=w.screen {f=w.constrainFrameRect(f,to:screen)}
            w.setFrame(f,display:false)
        }
        if compact || age<=Self.full {
            form.alphaValue=ease((age-0.76)/0.40)
            form.isHidden=age<0.76
        }
        if expand>=1 {compact=false}
        header.age=reduced ? 2.0:age
        header.nod=reduced ? 0:sin(F.pi*ease((age-changed)/0.28))
        header.needsDisplay=true
    }
    @objc private func tick(_ link:CADisplayLink) {
        guard !finished,let w=window else {return}
        let now=link.targetTimestamp
        let dt=last==0 ? 1.0/60:min(0.055,max(0,now-last))
        last=now
        if let start=departure {
            age += dt
            let elapsed=age-start
            if reduced {finish(nil);return}
            if elapsed<Self.loadTime {
                header.load=ease(elapsed/Self.loadTime)
                header.gaze *= exp(-dt*24)
                header.nod=0;header.needsDisplay=true
            } else {
                if flight==nil {takeOff()}
                let u=unit((elapsed-Self.loadTime)/AdoptionJump.duration)
                w.alphaValue=1-ease((u-0.13)/0.65)
                flyer.progress=u;flyer.needsDisplay=true
                if u>=1 {land()}
            }
            return
        }
        guard w.occlusionState.contains(.visible) else {return}
        if reduced && !compact && header.age==2 {return}
        age=reduced ? max(age,Self.full):age+dt
        if !compact && age-changed>0.32 && age-previousPaint<1.0/32 {return}
        let cursor=surface.convert(w.mouseLocationOutsideOfEventStream,from:nil)
        let aim=tanh((cursor.x-220)/142)
        header.gaze=reduced ? 0:mix(header.gaze,aim,1-exp(-16*(age-previousPaint)))
        previousPaint=age
        paintIntro()
    }
    @objc private func accept() {
        guard let w=window,let app,departure==nil,!finished,age>=Self.full else {return}
        if let editor=name.currentEditor() as? NSTextView,editor.hasMarkedText(){return}
        reflectName()
        guard confirm.isEnabled else {NSSound.beep();return}
        w.makeFirstResponder(nil)
        departure=age
        app.commitAdoption(header.coat,PetName.normalized(name.stringValue))
        w.ignoresMouseEvents=true;w.isMovable=false;name.isEditable=false
        w.standardWindowButton(.closeButton)?.isEnabled=false
        if reduced || display==nil {finish(nil)}
    }
    private func takeOff() {
        guard let app,let w=window else {return}
        anchor=w.convertPoint(toScreen:surface.convert(pt(220,238),to:nil))
        let screen=w.screen?.visibleFrame ?? w.frame
        let jump=AdoptionJump(anchor:anchor,mouse:NSEvent.mouseLocation,screen:screen,scale:app.canvas.scale)
        let area=CGRect(x:anchor.x+min(0,jump.end.x)-222,y:anchor.y-max(0,jump.end.y)-135,
                        width:abs(jump.end.x)+444,height:abs(jump.end.y)+520).integral
        let p=NSPanel(contentRect:area,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        p.backgroundColor = .clear;p.isOpaque=false;p.hasShadow=false;p.ignoresMouseEvents=true
        p.hidesOnDeactivate=false;p.animationBehavior = .none;p.level = .statusBar
        p.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle,.stationary]
        flyer.jump=jump;flyer.coat=header.coat
        flyer.frame=CGRect(origin:.zero,size:area.size)
        flyer.origin=pt(anchor.x-area.minX,area.maxY-anchor.y)
        p.contentView=flyer;flight=p
        header.departed=true;header.needsDisplay=true
        p.orderFrontRegardless()
    }
    private func land() {
        guard let app,let jump=flyer.jump else {finish(nil);return}
        finish(jump.landed(anchor:anchor,mouse:NSEvent.mouseLocation,mode:app.canvas.motion.mode))
    }
    private func finish(_ motion:Motion?) {
        guard !finished else {return}
        finished=true
        display?.invalidate();display=nil
        window?.delegate=nil;window?.orderOut(nil)
        app?.endAdoption(self,accepted:departure != nil,landing:motion)
        flight?.orderOut(nil);flight=nil
    }
    func windowShouldClose(_ sender:NSWindow)->Bool {departure==nil}
    func windowWillClose(_ notification:Notification){finish(nil)}
}


// Run from --check-adoption only, using the companion's isolated preference suite.
extension Adoption {
    func checkDraft(export:String?,cancel:Bool) {
        guard let app,app.checkAdoption,let w=window else {exit(30)}
        guard w.isVisible,swatches.count==6,app.panel.isVisible==false,
              header.coat==app.canvas.coat,name.stringValue==app.petName else {exit(31)}
        if cancel {
            pick(swatches[1]);name.stringValue="未保存";reflectName()
            w.performClose(nil)
            return
        }
        guard !compact,age>=Self.full,form.alphaValue==1,confirm.isEnabled else {exit(32)}
        func capture(_ file:String) {
            guard let export else {return}
            // Hold the open-eyed pose for the exported design reference only.
            header.age=2.0;header.gaze=0;header.nod=0;header.needsDisplay=true
            surface.layoutSubtreeIfNeeded()
            guard let rep=surface.bitmapImageRepForCachingDisplay(in:surface.bounds) else {exit(33)}
            surface.cacheDisplay(in:surface.bounds,to:rep)
            guard let data=rep.representation(using:.png,properties:[:]) else {exit(33)}
            do {try data.write(to:URL(fileURLWithPath:export).appendingPathComponent(file+".png"))}
            catch {print(error);exit(33)}
        }
        capture("V17领养窗口")
        for (i,coat) in Coat.allCases.enumerated() {
            swatches[i].performClick(nil)
            guard header.coat==coat,swatches.filter({$0.state == .on}).count==1,
                  swatches[i].state == .on,app.canvas.coat == .black,app.needsAdoption else {exit(34)}
        }
        func input(_ s:String) {
            if let e=name.currentEditor() {e.string=s}
            name.stringValue=s;reflectName()
        }
        input(String(repeating:"黑",count:PetName.limit+1));accept()
        guard !confirm.isEnabled,app.needsAdoption,departure==nil else {exit(35)}
        input("  ")
        guard confirm.isEnabled,form.count==0,PetName.normalized(name.stringValue)==PetName.fallback else {exit(36)}
        input(String(repeating:"🐈‍⬛",count:12))
        guard confirm.isEnabled,form.count==12 else {exit(37)}
        input("花卷")
        capture("V17领养三花")
        confirm.performClick(nil)
        accept()
        guard !app.needsAdoption,app.petName=="花卷",app.canvas.coat == .calico else {exit(38)}
        print("Native adoption window passed: six drafts, 12 graphemes, blank fallback, over-limit, confirmation")
    }
    var inFlight:Bool {flight?.isVisible==true && flight?.ignoresMouseEvents==true && header.departed}
}
