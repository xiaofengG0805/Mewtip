// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit
import QuartzCore

enum PlayAction:Int, CaseIterable {
    case feed, stamp, lift, roll, toss
    var name:String {["喂小鱼干","跺跺脚","拎起来","打个滚","甩出去"][rawValue]}
    var shortcut:String {["按下中键","单击鼠标","按住拖动","上下滚动","甩动时松手"][rawValue]}
    var hint:String {
        switch self {
        case .feed:return "按下鼠标滚轮，喂它一条小鱼干"
        case .stamp:return "轻点左键或右键，看它用哪只爪子跺脚"
        case .lift:return "按住左键拖动，停稳后松手轻放"
        case .roll:return "上滚向左，下滚向右，停下它会跑回来"
        case .toss:return "拎稳后快速甩动，在移动中松手"
        }
    }
    var duration:F {[3.6,1.65,3.45,4.30,3.7][rawValue]}
    var keyTime:F {[0.86,0.44,1.38,0.56,1.10][rawValue]}
}

// Fixed-step virtual input, completely separate from the desktop cat. Store
// only the current pose, not several seconds of frames or any raster images.
struct PlayMotion {
    let action:PlayAction
    private(set) var pose=Motion()
    private(set) var time:F=0
    private var next:Int
    init(_ action:PlayAction) {
        self.action=action
        next=action == .feed ? -199:-49
        pose.life=IdleLife(seed:1)
        pose.yaw=0.82;pose.heading=0.82
        advance(to:0)
    }
    static let cards:[Motion]=PlayAction.allCases.map {action in
        var preview=PlayMotion(action)
        preview.advance(to:action.keyTime)
        return preview.pose
    }
    mutating func advance(to seconds:F) {
        time=min(action.duration,max(time,seconds))
        let end=Int((time*120).rounded())
        let arena=CGRect(x:-1200,y:-900,width:2400,height:1800)
        while next<=end {
            let i=next,t=F(i)/120
            next+=1
            var mouse=CGPoint.zero,buttons=0,scroll:F=0
            switch action {
            case .feed:buttons=(20..<27).contains(i) ? 4:0
            case .stamp:
                if (26..<36).contains(i) {buttons=1}
                if (100..<110).contains(i) {buttons=2}
            case .lift:
                buttons=(14..<248).contains(i) ? 1:0
                let rise=ease((t-0.12)/0.66)
                let swing=21*sin(5*(t-0.84))*sin(F.pi*ease((t-0.62)/1.3))
                mouse=pt(39*rise+swing,-4+33*rise-34*ease((t-1.52)/0.50))
            case .roll:
                // The first return owns wheel input until frame 233 at 120 Hz.
                // Leave a brief pause before the second, opposite roll.
                scroll=i==20 ? 1:i==246 ? -1:0
            case .toss:
                let u=t-1.0
                let dx=28*(ease((u+0.92)/0.35)-1)+1540*max(-0.09,min(0,u))
                mouse=pt(dx,17*ease((t-0.17)/0.5))
                buttons=(4..<120).contains(i) ? 1:0
            }
            pose.pointer(to:mouse,dt:1/120,size:1,bounds:arena,buttons:buttons,wheel:scroll)
        }
    }
    func draw(_ c:CGContext,coat:Coat) {
        let i=action.rawValue
        // Framing for the five rehearsed paths, measured in local points.
        let z:F=[2.45,2.52,1.69,1.90,1.51][i]
        let centre:F=[46,46,49.6,44.56,118.7][i]
        let step:F=[0,0,1.69,1.82,0.865][i]
        var x=330+(pose.presented.x-centre)*step
        if action == .feed {x-=8*ease(time/0.61)*(1-ease((time-1.94)/0.68))}
        if action == .stamp {x+=5}
        let y0:F=action == .lift ? -45:action == .toss ? -31:-37
        let vertical:F=action == .toss ? 0.94:action == .lift ? 1.23:1.36
        let y=172-z*25-vertical*(pose.presented.y-y0)-(action == .roll ? 17:0)
        WelcomeArt.at(c,x,y) {
            drawCat(c,pose,z,coat:coat)
            if pose.grip>0.65 {WelcomeArt.arrow(c,9*z,-29*z,0.93)}
        }
    }
}

// Use the same line art and colours as the adoption window.
extension WelcomeArt {
    static func arrow(_ c:G,_ x:F,_ y:F,_ z:F=1) {
        at(c,x,y,z) {
            let a=CGMutablePath()
            a.addLines(between:[pt(0,0),pt(0,21),pt(5.4,15.8),pt(9.5,25),pt(13.5,23),pt(9.6,14.4),pt(17.2,14.4)])
            a.closeSubpath()
            shadow(c,1,2,0.20){outline(c,a,color(0xffffff),3)}
            patch(c,a,color(0x15151a))
        }
    }
    static func replay(_ c:G,_ x:F,_ y:F,_ col:Int) {
        at(c,x,y) {
            c.addArc(center:pt(0,1),radius:6,startAngle:-F.pi/2-0.38,endAngle:F.pi*1.03,clockwise:false)
            stroke(c,color(col),1.65)
            c.addLines(between:[pt(0.1,-8.1),pt(-3.7,-5.1),pt(-0.3,-1.9)]);stroke(c,color(col),1.65)
        }
    }
    static func symbol(_ c:G,_ i:Int,_ x:F,_ y:F,_ col:Int,_ z:F=1) {
        let a=color(col)
        at(c,x,y,z){
            switch i {
            case 0:
                c.move(to:pt(-5,0));c.addQuadCurve(to:pt(10,0),control:pt(2.5,-12))
                c.addQuadCurve(to:pt(-5,0),control:pt(2.5,12));c.closePath();stroke(c,a,1.8)
                c.addLines(between:[pt(-5,0),pt(-10,-4.5),pt(-10,4.5)]);c.closePath();stroke(c,a,1.8)
                oval(c,5,-1,2,2,a)
                c.move(to:pt(2,-5));c.addQuadCurve(to:pt(2,5),control:pt(-1,0));stroke(c,a,1.45)
            case 1: paw(c,0,-1,18,a,-0.19);line(c,-8,10,8,10,a,1.7)
            case 2:
                outline(c,rect(-10,-8,11,17,5.5),a,1.7)
                line(c,-4.5,-4,-4.5,-1,a,1.6)
                line(c,7,-8,7,7,a,1.55)
                for d:F in [-1,1] {
                    c.addLines(between:[pt(4,d*4.7),pt(7,d*8),pt(10,d*4.7)]);stroke(c,a,1.65)
                }
            case 3:
                for _ in 0..<2 {
                    c.rotate(by:F.pi)
                    c.move(to:pt(-9,-1));c.addCurve(to:pt(8,-5),control1:pt(-8,-11),control2:pt(4,-11));stroke(c,a,1.85)
                    c.addLines(between:[pt(3,-5),pt(8,-5),pt(8,-10)]);stroke(c,a,1.85)
                }
            default:
                c.move(to:pt(-10,7));c.addCurve(to:pt(10,4),control1:pt(-6,-7),control2:pt(3,-12));stroke(c,a,1.8)
                c.addLines(between:[pt(4,2),pt(10,5),pt(11,-2)]);stroke(c,a,1.8)
                line(c,-3,6,0,2,a,1.6)
            }
        }
    }
    static func thumbnail(_ c:G,_ i:Int,_ center:F,_ y:F,_ coat:Coat) {
        let m=PlayMotion.cards[i]
        let z:[F]=[1.00,1.015,0.78,1.10,1.01]
        let adj:[F]=[-2,2,0,2,6]
        let base:[F]=[-1,-3,-4,2,1]
        at(c,center+adj[i],y+base[i]) {
            // The airborne pose's distant shadow would fall below the caption.
            drawCat(c,m,z[i],coat:coat,groundShadow:i==4 ? 0:1)
            let gold=color(0xe69b24)
            if i==2 {
                arrow(c,9,-26,0.61)
            } else if i==3 {
                c.move(to:pt(-23,-17));c.addQuadCurve(to:pt(-31,-1),control:pt(-30,-11));stroke(c,gold,1.75)
                c.move(to:pt(24,14));c.addQuadCurve(to:pt(32,-3),control:pt(31,8));stroke(c,gold,1.75)
            } else if i==4 {
                line(c,-44,-11,-32,-11,gold,1.8);line(c,-38,-16,-25,-16,gold,1.8)
            }
        }
    }
}


private func night(_ v:NSView)->Bool {
    v.effectiveAppearance.bestMatch(from:[.aqua,.darkAqua]) == .darkAqua
}

enum PanelPage:Int, CaseIterable {
    case appearance, interaction, play
    var title:String { ["外观","跟随与互动","陪它玩"][rawValue] }
    // Keep the existing shortcuts for returning users.
    var key:String { ["1","f","2"][rawValue] }
}

final class PlayButton:PanelButton {
    enum Purpose {case tab(PanelPage), size(Int), card(PlayAction), replay, follow, listen}
    let purpose:Purpose
    var coat:Coat = .black {didSet {if oldValue != coat {needsDisplay=true}}}
    init(_ purpose:Purpose,_ frame:NSRect) {
        self.purpose=purpose
        super.init(frame:frame)
        switch purpose {
        case let .tab(page):title=page.title;toolTip=page.title+"  ⌘"+page.key.uppercased()
        case let .size(i):title=["小号","标准","大号"][i];toolTip="显示大小 · "+title
        case let .card(action):title=action.name;toolTip=action.hint;setAccessibilityHelp(action.hint)
        case .replay:title="重播"
        case .follow:title="预览跟随"
        case .listen:title="试听"
        }
        setAccessibilityLabel(title)
    }
    required init?(coder:NSCoder){fatalError()}
    override func keyDown(with event:NSEvent) {
        if let strip=superview as? PanelStrip,[123,124].contains(event.keyCode),
           event.modifierFlags.intersection([.control,.option,.command]).isEmpty {
            let next=tag+(event.keyCode==123 ? -1:1)
            if strip.buttons.indices.contains(next) {
                let b=strip.buttons[next]
                window?.makeFirstResponder(b);b.performClick(nil)
            }
            return
        }
        super.keyDown(with:event)
    }
    private func tabIcon(_ c:CGContext,_ page:PanelPage,_ x:F,_ y:F,_ tint:Int) {
        let fill=color(tint)
        WelcomeArt.at(c,x,y){
            switch page {
            case .appearance:
                // The same pointed ears and bright round eyes as the desktop cat.
                let head=CGMutablePath()
                head.move(to:pt(-7,0))
                head.addQuadCurve(to:pt(-6.2,-6.3),control:pt(-7.6,-7.8))
                head.addLine(to:pt(-2.5,-3.6))
                head.addQuadCurve(to:pt(2.5,-3.6),control:pt(0,-4.4))
                head.addLine(to:pt(6.2,-6.3))
                head.addQuadCurve(to:pt(7,0),control:pt(7.6,-7.8))
                head.addCurve(to:pt(-7,0),control1:pt(9.2,8.9),control2:pt(-9.2,8.9))
                head.closeSubpath()
                WelcomeArt.patch(c,head,fill)
                let p=PanelInk(self)
                let eye=tint==p.markerInk ? (p.game && !night(self) ? 0x214840:p.gold):p.paper
                for x:F in [-2.65,2.65] {oval(c,x,1.3,2.45,3,color(eye))}
            case .interaction:
                for i in -1...1 {
                    let y=F(i)*4.8,x:F=i==0 ? -2.5:2.5
                    WelcomeArt.line(c,-6.6,y,x-2,y,fill,1.4)
                    WelcomeArt.line(c,x+2,y,6.6,y,fill,1.4)
                    WelcomeArt.outline(c,CGPath(ellipseIn:CGRect(x:x-1.65,y:y-1.65,width:3.3,height:3.3),transform:nil),fill,1.4)
                }
            case .play:WelcomeArt.paw(c,0,0,15,fill,-0.16)
            }
        }
    }
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        c.setLineCap(.round);c.setLineJoin(.round)
        let p=PanelInk(self),on=state == .on
        switch purpose {
        case .tab,.size:
            let strip=superview as? PanelStrip
            let underMarker=strip?.covers(self) ?? on
            let isTab=strip is PlayTabs
            if !isTab && p.game {
                let key=WelcomeArt.rect(3,1,bounds.width-6,bounds.height-5,6)
                c.saveGState();c.translateBy(x:0,y:on ? 1:2.5)
                WelcomeArt.patch(c,key,color(p.keyEdge));c.restoreGState()
                WelcomeArt.patch(c,key,color(on ? p.primary:p.card))
                WelcomeArt.outline(c,key,color(p.keyEdge),1.2)
            }
            if pressed || (hover && !on) {
                let tile=WelcomeArt.rect(2,1,bounds.width-4,bounds.height-2,p.game ? 7:13)
                WelcomeArt.patch(c,tile,color(p.ink,pressed ? 0.1:0.05))
            }
            let tint:Int
            if isTab {tint=underMarker ? p.markerInk:(hover || p.game ? p.ink:p.secondary)}
            else if p.game {tint=on ? p.onPrimary:p.ink}
            else {tint=underMarker ? p.onPrimary:p.ink}
            if case let .tab(page)=purpose {
                tabIcon(c,page,bounds.midX-F(title.count)*6.5-3,bounds.midY,tint)
                WelcomeArt.textLine(c,title,bounds.midX+11,bounds.midY,13,tint,on ? "Semibold":"Medium")
            } else {
                WelcomeArt.textLine(c,title,bounds.midX,bounds.midY-(p.game ? 1:0),12.5,tint,on ? "Semibold":"Medium")
            }
        case let .card(action):
            drawCard(c,p)
            WelcomeArt.at(c,bounds.midX,37,0.77){WelcomeArt.thumbnail(c,action.rawValue,0,0,coat)}
            WelcomeArt.textLine(c,action.name,bounds.midX,75,13,p.ink,"Semibold")
            WelcomeArt.textLine(c,action.shortcut,bounds.midX,96,11.5,p.secondary,"Regular")
            if on {drawCheck(c,p,13,13)}
        case .follow,.replay,.listen:
            let follow:Bool
            if case .follow=purpose {follow=true} else {follow=false}
            var tint=isEnabled ? p.ink:p.secondary
            if follow || p.game {
                keyCap(c,p,follow ? p.gold:p.card)
                if follow {tint=p.buttonInk}
                c.translateBy(x:0,y:-1.5)
            } else {
                let tile=WelcomeArt.rect(1,1,bounds.width-2,bounds.height-2,11)
                WelcomeArt.patch(c,tile,color(p.rail))
                if isEnabled && (hover || pressed){WelcomeArt.patch(c,tile,color(p.ink,pressed ? 0.15:0.06))}
            }
            let x=bounds.midX-F(title.count)*6-3.5
            if case .listen=purpose {
                for i in -2...2 {
                    let h:F=[2,4,6,3.5,2][i+2],xx=x+F(i)*2.6
                    WelcomeArt.line(c,xx,bounds.midY-h,xx,bounds.midY+h,color(tint),1.45)
                }
            } else {
                WelcomeArt.at(c,x,bounds.midY,0.83){WelcomeArt.replay(c,0,0,tint)}
            }
            WelcomeArt.textLine(c,title,bounds.midX+10,bounds.midY,12,tint,"Medium")
        }
    }
}

// Use the same segmented appearance for pages and size, while preserving
// individual focus, VoiceOver titles and arrow-key selection.
class PanelStrip:NSView {
    private(set) var buttons=[PlayButton]()
    override var isFlipped:Bool {true}
    init(_ x:Int,_ y:Int,_ h:Int,_ segments:[(PlayButton.Purpose,Int)]) {
        let w=segments.reduce(6){$0+$1.1}
        super.init(frame:NSRect(x:x,y:y,width:w,height:h))
        var left=3
        for (i,item) in segments.enumerated() {
            let b=PlayButton(item.0,NSRect(x:left,y:3,width:item.1,height:h-6))
            b.tag=i;addSubview(b);buttons.append(b)
            left+=item.1
        }
    }
    required init?(coder:NSCoder){fatalError()}
    private let motion=PanelTween()
    private var marker=NSRect.zero
    private var selectedIndex:Int?
    func covers(_ button:PlayButton)->Bool {
        marker.contains(pt(button.frame.midX,button.frame.midY))
    }
    func settle(){motion.finish()}
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self)
        if self is PlayTabs {
            if p.game {
                let key=WelcomeArt.rect(marker.minX+2,marker.minY,marker.width-4,marker.height,7)
                WelcomeArt.patch(c,key,color(p.marker))
            } else if p.dim {
                WelcomeArt.patch(c,WelcomeArt.rect(marker.minX+1,marker.minY,marker.width-2,marker.height,14),color(p.marker))
            } else {
                let h=marker.midY+3
                let x=marker.minX+4,w=marker.width-8
                c.addLines(between:[pt(x,h),pt(x+w*0.32,h-2),pt(x+w-2,h-4),pt(x+w-5,h+3),
                                    pt(x+w,h+9),pt(x+w*0.62,h+8),pt(x+1,h+10),pt(x+4,h+5)])
                c.closePath();c.setFillColor(color(p.marker));c.fillPath()
            }
        } else if !p.game {
            WelcomeArt.patch(c,WelcomeArt.rect(0,0,bounds.width,bounds.height,bounds.midY),color(p.rail))
            WelcomeArt.patch(c,WelcomeArt.rect(marker.minX,marker.minY,marker.width,marker.height,marker.height/2),color(p.primary))
        }
    }
    func select(_ index:Int) {
        guard buttons.indices.contains(index) else {return}
        let start=marker,dest=buttons[index].frame
        // AppKit may change a control's state before dispatching its action.
        // Reconcile every button, but animate only when the destination changes.
        for b in buttons {b.choose(b.tag==index)}
        guard selectedIndex != index else {return}
        selectedIndex=index
        let p=PanelInk(self)
        if start.isEmpty || (p.game && !(self is PlayTabs)){
            motion.finish()
            marker=dest;needsDisplay=true
            return
        }
        motion.start(self,seconds:p.theme.duration){[weak self] t in
            guard let self else {return}
            let u=p.game ? t:t+0.14*t*t*sin(.pi*t)
            let old=self.marker
            self.marker=NSRect(x:mix(start.minX,dest.minX,u),y:dest.minY,
                               width:mix(start.width,dest.width,u),height:dest.height)
            self.needsDisplay=true
            for b in self.buttons where old.contains(pt(b.frame.midX,b.frame.midY)) != self.covers(b) {
                b.needsDisplay=true
            }
        }
    }
}

final class PlayTabs:PanelStrip {
    var preferences:PlayButton {buttons[0]}
    var interaction:PlayButton {buttons[1]}
    var play:PlayButton {buttons[2]}
    init() {
        super.init(110,15,38,[(.tab(.appearance),90),(.tab(.interaction),130),(.tab(.play),102)])
        select(0)
    }
    required init?(coder:NSCoder){fatalError()}
}

// A short, deterministic cursor path. The real follow model runs in its own
// coordinate system so selecting a mode never sends mouse events to the Mac.
final class FollowStage:NSView {
    var coat:Coat = .black {didSet{needsDisplay=true}}
    private(set) var pose=Motion()
    private(set) var cursor=CGPoint.zero
    private var link:CADisplayLink?
    private var last:Double=0
    private var elapsed:F=0
    private var step=0
    var playing:Bool {link != nil}
    override var isFlipped:Bool {true}
    // Use the same point in the demonstration to compare modes at rest.
    func showFrame(_ mode:FollowMode,time:F=0.425) {
        stop()
        pose=Motion();pose.mode=mode;pose.life=IdleLife(seed:14)
        elapsed=0;step=0
        advance(to:time)
    }
    func replay(_ mode:FollowMode,reduce:Bool=NSWorkspace.shared.accessibilityDisplayShouldReduceMotion) {
        if reduce {showFrame(mode);return}
        showFrame(mode,time:0)
        guard let window,window.isVisible,!isHiddenOrHasHiddenAncestor else {return}
        let driver=window.displayLink(target:self,selector:#selector(tick(_:)))
        link=driver
        updateVisibility(window.occlusionState.contains(.visible))
        driver.add(to:.main,forMode:.common)
    }
    func advance(to t:F) {
        let arena=CGRect(x:-1200,y:-900,width:2400,height:1800)
        elapsed=min(3,t)
        while step<=Int(elapsed*120) {
            let u=F(step)/120
            let out=ease((u-0.18)/0.5),back=ease((u-1.18)/0.42)
            cursor=pt(-154+256*out-239*back+106*ease((u-2.05)/0.32),0)
            pose.pointer(to:cursor,dt:1/120,size:1,bounds:arena,buttons:0)
            step+=1
        }
        needsDisplay=true
        if elapsed>=3 {stop()}
    }
    @objc private func tick(_ sender:CADisplayLink) {
        guard !isHiddenOrHasHiddenAncestor,let window,window.isVisible else {stop();return}
        guard window.occlusionState.contains(.visible) else {updateVisibility(false);return}
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {showFrame(pose.mode);return}
        let dt=last==0 ? 0:min(0.05,max(0,sender.targetTimestamp-last))
        last=sender.targetTimestamp
        advance(to:elapsed+dt)
    }
    func updateVisibility(_ visible:Bool) {
        guard let link,link.isPaused == visible else {return}
        last=0
        link.isPaused = !visible
    }
    func stop(){link?.invalidate();link=nil;last=0}
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        c.saveGState();c.clip(to:bounds)
        c.setLineJoin(.round);c.setLineCap(.round)
        let scale=bounds.width/720
        c.scaleBy(x:scale,y:scale)
        c.translateBy(x:336,y:0)
        WelcomeArt.arrow(c,cursor.x*1.59,26,1.20)
        c.translateBy(x:pose.presented.x*1.59,y:66-pose.presented.y*1.59)
        drawCat(c,pose,1.59,coat:coat)
        c.restoreGState()
    }
}

private final class ActionStage:NSView {
    var clip=PlayMotion(.feed)
    var coat:Coat = .black
    override var isFlipped:Bool {true}
    override func draw(_ dirtyRect:NSRect){
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        c.saveGState()
        c.clip(to:bounds)
        drawPose(c)
        c.restoreGState()
    }
    func drawPose(_ c:CGContext){
        let wide=clip.action == .roll || clip.action == .toss
        let zoom:F=wide ? 0.665:0.84
        c.translateBy(x:bounds.midX,y:bounds.midY)
        c.scaleBy(x:zoom,y:zoom)
        c.translateBy(x:-330,y:-100)
        clip.draw(c,coat:coat)
    }
}

final class Playground:NSView {
    weak var sounds:CatSounds?
    private let stage=ActionStage(frame:NSRect(x:26,y:63,width:496,height:174))
    private(set) var nickname=""
    private var link:CADisplayLink?
    private var last:Double=0
    private var wheelOn=true,tapOn=true,liftOn=true
    private(set) var cards=[PlayButton]()
    let again=PlayButton(.replay,NSRect(x:444,y:265,width:79,height:34))
    let hint=NSTextField(labelWithString:"")
    var active:PlayAction {stage.clip.action}
    var playing:Bool {link != nil}
    var elapsed:F {stage.clip.time}
    var coat:Coat {stage.coat}
    override var isFlipped:Bool {true}
    init() {
        super.init(frame:NSRect(x:0,y:0,width:548,height:458))
        addSubview(stage)
        hint.frame=NSRect(x:56,y:273,width:380,height:23)
        hint.font = .systemFont(ofSize:13,weight:.medium)
        hint.lineBreakMode = .byTruncatingTail
        addSubview(hint)
        again.target=self;again.action=#selector(replay)
        addSubview(again)
        for item in PlayAction.allCases {
            let b=PlayButton(.card(item),NSRect(x:25+101*item.rawValue,y:315,width:94,height:118))
            b.tag=item.rawValue;b.target=self;b.action=#selector(pick(_:))
            cards.append(b);addSubview(b)
        }
        showFrame(.feed,time:PlayAction.feed.keyTime)
    }
    required init?(coder:NSCoder){fatalError()}
    func refreshTheme(){
        hint.textColor=NSColor(cgColor:color(PanelInk(self).ink))
        needsDisplay=true
    }
    func sync(coat:Coat,name:String,wheel:Bool,tap:Bool,lift:Bool) {
        stage.coat=coat;stage.needsDisplay=true
        for b in cards {b.coat=coat}
        nickname=name;stage.setAccessibilityLabel(name+"的动作预览")
        wheelOn=wheel;tapOn=tap;liftOn=lift;updateHint()
    }
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self)
        // Show which part of the mouse is used for the selected action.
        WelcomeArt.at(c,37,282) {
            c.setLineCap(.round)
            let mouse=WelcomeArt.rect(-7,-10,14,20,7)
            WelcomeArt.clipTo(c,mouse) {
                if active == .stamp || active == .lift || active == .toss {
                    let w:F=active == .stamp ? 14:7
                    WelcomeArt.patch(c,WelcomeArt.rect(-7,-10,w,9),color(p.gold))
                }
            }
            WelcomeArt.outline(c,mouse,color(p.ink),1.45)
            WelcomeArt.line(c,-6.8,-1,6.8,-1,color(p.ink),1.2)
            WelcomeArt.line(c,0,-10,0,-1,color(p.ink),1.2)
            if active == .feed || active == .roll {
                let wheel=WelcomeArt.rect(-1.95,-8.1,3.9,6.6,1.9)
                WelcomeArt.patch(c,wheel,color(p.gold))
                WelcomeArt.outline(c,wheel,color(p.ink),1.05)
            }
        }
    }
    private func updateHint() {
        let off:Bool
        switch active {
        case .stamp:off = !tapOn
        case .lift,.toss:off = !liftOn
        case .roll:off = !wheelOn
        case .feed:off=false
        }
        hint.stringValue=off ? "桌面互动已关闭，仍可在这里预览":active.hint
        again.tag=active.rawValue;again.toolTip="再看一次 · "+active.name
        again.setAccessibilityLabel("重播"+active.name)
        needsDisplay=true
    }
    func showFrame(_ action:PlayAction,time:F) {
        if playing {sounds?.stop()}
        stop()
        stage.clip=PlayMotion(action)
        stage.clip.advance(to:time)
        stage.needsDisplay=true
        for b in cards {b.choose(b.tag==action.rawValue)}
        updateHint()
    }
    @objc private func pick(_ b:PlayButton) {
        guard case let .card(action)=b.purpose else {return}
        play(action)
    }
    @objc private func replay(){play(active)}
    func play(_ action:PlayAction,reduce:Bool=NSWorkspace.shared.accessibilityDisplayShouldReduceMotion) {
        if reduce {showFrame(action,time:action.keyTime);return}
        showFrame(action,time:0)
        guard let window,!isHidden,window.isVisible else {return}
        let driver=window.displayLink(target:self,selector:#selector(tick(_:)))
        link=driver
        updateVisibility(window.occlusionState.contains(.visible))
        driver.add(to:.main,forMode:.common)
    }
    @objc private func tick(_ sender:CADisplayLink){
        guard !isHidden,let window,window.isVisible else {stop();return}
        guard window.occlusionState.contains(.visible) else {updateVisibility(false);return}
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            showFrame(active,time:active.keyTime);return
        }
        let now=sender.targetTimestamp
        let dt=last==0 ? 0:min(0.050,max(0,now-last))
        last=now
        advance(dt)
    }
    func advance(_ dt:F){
        let target=elapsed+dt
        let before=sounds?.audible==true ? SoundFrame(stage.clip.pose):nil
        stage.clip.advance(to:target)
        if let before {sounds?.advance(from:before,to:stage.clip.pose)}
        stage.needsDisplay=true
        if elapsed>=active.duration {stop()}
    }
    func updateVisibility(_ visible:Bool) {
        guard let link,link.isPaused == visible else {return}
        last=0
        link.isPaused = !visible
    }
    func stop(){link?.invalidate();link=nil;last=0}
}
