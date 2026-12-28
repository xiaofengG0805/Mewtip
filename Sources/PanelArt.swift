// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit
import QuartzCore

enum PanelTheme:String,CaseIterable {
    case journal,console
    static let key="panelTheme"
    var title:String { self == .journal ? "奶油手账":"薄荷掌机" }
    static func read(_ prefs:UserDefaults)->Self {
        Self(rawValue:prefs.string(forKey:key) ?? "") ?? .journal
    }
    var duration:Double { self == .console ? 0.16:0.245 }
}

final class PanelWindow:NSWindow {
    var theme:PanelTheme = .journal
}

// A window owns its theme. Preview tiles can paint either theme without
// changing application appearance or the window's current selection.
struct PanelInk {
    let theme:PanelTheme
    let dim:Bool
    init(_ view:NSView,_ override:PanelTheme?=nil) {
        theme=override ?? (view.window as? PanelWindow)?.theme ?? .journal
        dim=view.effectiveAppearance.bestMatch(from:[.aqua,.darkAqua]) == .darkAqua
    }
    var game:Bool { theme == .console }
    var ink:Int { game ? (dim ? 0xe2fbf5:0x223343):(dim ? 0xffefd9:0x402f24) }
    var secondary:Int { game ? (dim ? 0xb1c8c6:0x475963):(dim ? 0xd8bea2:0x785d4a) }
    var gold:Int { game ? 0xffda75:0xffcf5c }
    var card:Int { game ? (dim ? 0x303e47:0xfffefa):(dim ? 0x413832:0xfffef9) }
    var paper:Int { game ? (dim ? 0x222e35:0xf2f0e3):(dim ? 0x2c2624:0xfffaf0) }
    var line:Int { game ? (dim ? 0x475a63:0xacb8b1):(dim ? 0x655445:0xd8c3a2) }
    var chosen:Int { game ? (dim ? 0x395d58:0xffda75):(dim ? 0x624632:0xffe394) }
    var edge:Int { game ? (dim ? 0x91dac7:0x223343):(dim ? 0xf7c972:0x402f24) }
    var rail:Int { game ? (dim ? 0x3a4b50:0xe1e6dd):(dim ? 0x4a3e35:0xf4ebd9) }
    var primary:Int { game ? (dim ? 0x8adfc7:0x214840):(dim ? 0xffd475:0x452f23) }
    var onPrimary:Int { dim ? 0x252221:0xfffcf0 }
    var marker:Int { game ? (dim ? 0x99e6cf:ink):gold }
    var markerInk:Int { game && !dim ? 0xf2fff9:0x292622 }
    var buttonInk:Int { game ? 0x223343:0x402f24 }
    var button:Int { game ? 0xff846c:0xffd566 }
    var keyEdge:Int { game ? (dim ? 0x142128:0x223343):(dim ? 0x1b1310:0x402f24) }
}

// Only allocate a display link for a short interpolation. An interruption
// begins at the visible value. No polling is needed while the UI rests.
final class PanelTween:NSObject {
    private var link:CADisplayLink?
    private var began:CFTimeInterval=0
    private var duration:Double=0
    private var update:((CGFloat)->Void)?
    private weak var view:NSView?
    func start(_ view:NSView,seconds:Double,update:@escaping(CGFloat)->Void) {
        stop()
        guard view.canAnimatePanel else {update(1);return}
        self.view=view;self.update=update;duration=seconds;began=CACurrentMediaTime()
        let driver=view.window!.displayLink(target:self,selector:#selector(tick(_:)))
        link=driver;driver.add(to:.main,forMode:.common)
    }
    private func stop(){link?.invalidate();link=nil;update=nil}
    func finish(){let end=update;stop();end?(1)}
    @objc private func tick(_ sender:CADisplayLink){
        let t=unit((sender.targetTimestamp-began)/duration)
        if t>=1 || view?.canAnimatePanel != true {finish();return}
        update?(1-pow(1-t,3))
    }
}

extension NSView {
    var canAnimatePanel:Bool {
        window?.isVisible==true && !isHiddenOrHasHiddenAncestor &&
        !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }
    func panelEntrance(_ theme:PanelTheme){
        guard canAnimatePanel,let layer else {return}
        let fade=CABasicAnimation(keyPath:"opacity")
        fade.fromValue=0.3;fade.toValue=1
        fade.duration=theme.duration*0.78
        fade.timingFunction=CAMediaTimingFunction(name:.easeOut)
        layer.add(fade,forKey:"panel.enter")
        let y=CAKeyframeAnimation(keyPath:"transform.translation.y")
        y.values=theme == .journal ? [-4,0.55,0]:[-2,0]
        y.duration=theme.duration
        y.timingFunction=CAMediaTimingFunction(name:.easeOut)
        layer.add(y,forKey:"panel.lift")
    }
}

// All illustration coordinates are in the same flipped 548 × 458 space
// as the native controls. The moving cat is never part of this drawing.
enum PanelArt {
    typealias A=WelcomeArt
    static func draw(_ c:CGContext,_ p:PanelInk,_ page:PanelPage){
        c.saveGState()
        c.setLineCap(.round);c.setLineJoin(.round)
        A.patch(c,A.rect(0,0,548,458),color(p.paper))
        if p.game {console(c,p)} else {journal(c,p,page)}
        if page != .play {
            let y:F=page == .interaction ? 355:394
            c.saveGState()
            if !p.game {c.setLineDash(phase:0,lengths:[3,4])}
            A.line(c,27,y,521,y,color(p.line),1)
            c.restoreGState()
            if p.game {
                pixel(c,27,271,2,["11000","11110","11111","11110","11000"],0xe76f59)
            } else {
                A.at(c,27,277,1,-0.04) {
                    let width:F=page == .interaction ? 68:41
                    oval(c,width/2,0,width+4,16,color(p.dim ? 0x815634:0xffde7a))
                }
            }
        }
        c.restoreGState()
    }
    private static func journal(_ c:CGContext,_ p:PanelInk,_ page:PanelPage){
        let cocoa=color(p.dim ? 0xe5c695:0x543928)
        A.patch(c,A.rect(0,0,548,247),color(p.dim ? 0x352e29:0xfff4d9))
        c.beginPath()
        for x in stride(from:10,to:548,by:14) {
            for y in stride(from:9,to:247,by:14) {
                c.addEllipse(in:CGRect(x:F(x)-0.8,y:F(y)-0.8,width:1.6,height:1.6))
            }
        }
        c.setFillColor(color(0xd6a361,p.dim ? 0.16:0.33));c.fillPath()
        if page == .appearance {
            let sun=CGMutablePath()
            sun.move(to:pt(108,103))
            sun.addCurve(to:pt(210,74),control1:pt(126,76),control2:pt(183,66))
            sun.addCurve(to:pt(265,143),control1:pt(258,86),control2:pt(269,111))
            sun.addCurve(to:pt(188,226),control1:pt(272,206),control2:pt(237,227))
            sun.addCurve(to:pt(108,103),control1:pt(91,243),control2:pt(62,150))
            A.patch(c,sun,color(p.dim ? 0x895a34:0xffdc81))
            c.move(to:pt(99,202));c.addQuadCurve(to:pt(248,213),control:pt(151,218))
            c.addLine(to:pt(224,220));c.addLine(to:pt(249,221));stroke(c,color(0xcc8740,0.52),2)
            for (x,y,a,b):(F,F,F,F) in [(118,97,102,88),(130,91,122,76),(140,88,142,77),(250,163,263,156),(251,172,268,174)] {
                A.line(c,x,y,a,b,cocoa,2.3)
            }
            let heart=CGMutablePath()
            heart.move(to:pt(257,99))
            heart.addCurve(to:pt(259,83),control1:pt(238,79),control2:pt(255,73))
            heart.addCurve(to:pt(257,99),control1:pt(272,73),control2:pt(280,91))
            A.patch(c,heart,color(0xff826a));A.outline(c,heart,cocoa,1.65)
        }
        func star(_ x:F,_ y:F,_ count:Int,_ r:F,_ angle:F) {
            let path=CGMutablePath()
            for i in 0..<count*2 {
                let a=angle+F(i)*F.pi/F(count),rr=i%2==0 ? r:r*0.48
                let point=pt(x+sin(a)*rr,y-cos(a)*rr)
                if i==0 {path.move(to:point)} else {path.addLine(to:point)}
            }
            path.closeSubpath()
            A.patch(c,path,color(0xffcc4b));A.outline(c,path,cocoa,1.7)
        }
        star(65,133,5,14,-0.28);star(485,94,4,10,0.16)
        A.line(c,503,110,507,108,color(0x80a690),2.4)
        A.line(c,504,116,510,118,color(0x80a690),2.4)
        c.saveGState()
        c.setLineDash(phase:0,lengths:[3,4])
        c.move(to:pt(503,166))
        c.addCurve(to:pt(500,181),control1:pt(465,176),control2:pt(498,200))
        c.addCurve(to:pt(461,200),control1:pt(500,167),control2:pt(472,200))
        stroke(c,color(0xdc7c54),1.9);c.restoreGState()
        A.line(c,0,247,548,247,color(p.line),1.2)
        A.at(c,274,247,1,-0.055) {
            let tape=A.rect(-37,-7,74,14,0)
            A.patch(c,tape,color(0xfcb297,0.78))
            A.clipTo(c,tape){
                for x in stride(from:-42,to:45,by:10) {
                    A.line(c,F(x),-8,F(x-8),8,color(0xdf7965,0.30),4)
                }
            }
        }
    }
    private static func pixel(_ c:CGContext,_ x:F,_ y:F,_ size:F,_ rows:[String],_ hex:Int) {
        c.setFillColor(color(hex))
        for (row,bits) in rows.enumerated(){
            for (col,bit) in bits.enumerated() where bit=="1" {
                c.fill(CGRect(x:x+F(col)*size,y:y+F(row)*size,width:size,height:size))
            }
        }
    }
    private static func console(_ c:CGContext,_ p:PanelInk){
        let rim=color(p.dim ? 0x10191f:0x223343)
        A.line(c,0,453,548,453,color(p.line,0.5),2)
        A.patch(c,A.rect(0,454,548,4),color(p.line,0.75))
        let screen=A.rect(23,61,502,178,11)
        A.outline(c,screen,color(p.line,0.5),8)
        A.clipTo(c,screen){
            A.wash(c,pt(0,61),pt(0,239),p.dim ? [0x1c4548,0x235b52]:[0x8ad9c4,0xc0efd1])
            for y in stride(from:65,to:239,by:3) {A.line(c,23,F(y),525,F(y),color(0xffffff,0.095),0.8)}
            A.line(c,23,65,525,65,color(0x366859,0.30),4)
            let cloud=color(p.dim ? 0xcaffef:0xf0fff7,p.dim ? 0.16:0.82)
            for pair:(F,F) in [(76,118),(245,82),(450,110)] {
                A.at(c,pair.0,pair.1){
                    for (x,y,w,h):(F,F,F,F) in [(0,14,50,5),(5,9,41,5),(13,5,25,4),(17,0,16,5)] {
                        A.patch(c,A.rect(x,y,w,h),cloud)
                    }
                }
            }
            for x:F in [25,523] {
                A.at(c,x,0) {
                    if x>100 {c.scaleBy(x:-1,y:1)}
                    for (a,h,w):(F,F,F) in [(0,14,17),(17,25,10),(27,34,14),(41,25,12),(53,12,20),(73,7,31)] {
                        A.patch(c,A.rect(a,224-h,w,h),color(0x337a70,0.39))
                    }
                    A.line(c,8,230,22,230,color(0x55a18d),2)
                    A.line(c,30,230,34,230,color(0x55a18d),2)
                }
            }
            A.line(c,24,224,524,224,color(0x39897c),2)
            for (x,y):(F,F) in [(107,151),(269,128),(467,157)] {
                A.patch(c,A.rect(x-5,y-1.5,11,3),color(0xfff6a2))
                A.patch(c,A.rect(x-1,y-5.5,3,11),color(0xfff6a2))
            }
            for x:F in [39,60,81] {
                pixel(c,x,77,2,["01100110","11111111","11111111","11111111","01111110","00111100","00011000"],0x243544)
                pixel(c,x,77,2,["00000000","01100110","01111110","01111110","00111100","00011000"],0xff7a65)
            }
            let battery=color(p.dim ? 0x9df6d9:0x225951)
            A.outline(c,A.rect(483,79,19,10),battery,1.8)
            for x:F in [486,491,496] {A.patch(c,A.rect(x,81.5,3,5),battery)}
            A.patch(c,A.rect(504,82,2,4),battery)
        }
        A.outline(c,screen,rim,2.8)
        for x:F in [443,450,457,464] {A.line(c,x,42,x+4,33,color(p.secondary,0.38),3)}
    }
}


// Two live, vector-rendered samples use the user's coat. The tray stays
// inside the settings window so it cannot trigger desktop gestures.
final class PaletteButton:PanelButton {
    override func draw(_ dirtyRect:NSRect){
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self)
        let box=WelcomeArt.rect(2,2,32,32,p.game ? 8:16)
        WelcomeArt.patch(c,box,color(p.card,hover || pressed ? 1:0.85))
        WelcomeArt.outline(c,box,color(p.ink,hover ? 0.7:0.28),1)
        let shape=CGMutablePath()
        shape.move(to:pt(22,26))
        shape.addCurve(to:pt(8,18),control1:pt(16,29),control2:pt(8,25))
        shape.addCurve(to:pt(28,17),control1:pt(8,5),control2:pt(28,5))
        shape.addCurve(to:pt(22,21),control1:pt(28,22),control2:pt(25,20))
        shape.addCurve(to:pt(22,26),control1:pt(19,23),control2:pt(25,24))
        WelcomeArt.outline(c,shape,color(p.ink),1.6)
        oval(c,13,19.5,3.7,3.7,color(0xe77853))
        oval(c,16,14,3.7,3.7,color(0xe3a025))
        oval(c,22,14.5,3.7,3.7,color(0x46a28f))
    }
}

final class ThemeSample:PanelButton {
    override var acceptsFirstResponder:Bool {true}
    let theme:PanelTheme
    var coat:Coat = .black
    init(_ theme:PanelTheme,x:F) {
        self.theme=theme
        super.init(frame:NSRect(x:x,y:97,width:112,height:104))
        title=theme.title;setAccessibilityLabel(title)
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ dirtyRect:NSRect){
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self,theme),host=PanelInk(self),on=state == .on
        let tile=WelcomeArt.rect(2,2,108,100,12)
        WelcomeArt.patch(c,tile,color(host.card))
        let sample=WelcomeArt.rect(6,6,100,66,9)
        WelcomeArt.clipTo(c,sample){
            WelcomeArt.patch(c,sample,color(p.paper))
            WelcomeArt.at(c,p.game ? -1:-14,-12,0.26){PanelArt.draw(c,p,.appearance)}
            WelcomeArt.at(c,52,46){
                drawCat(c,WelcomeArt.seatedPose(0.06),0.77,coat:coat)
            }
            WelcomeArt.patch(c,WelcomeArt.rect(73,49,22,8,3),color(p.button))
            WelcomeArt.at(c,84,53,0.42){WelcomeArt.symbol(c,0,0,0,p.buttonInk)}
        }
        if pressed || hover {WelcomeArt.patch(c,tile,color(host.ink,pressed ? 0.12:0.04))}
        WelcomeArt.outline(c,tile,color(on ? host.primary:host.line,hover || on ? 1:0.8),on ? 2:1)
        WelcomeArt.textLine(c,title,56,86,13,host.ink,on ? "Semibold":"Medium")
        if on {drawCheck(c,host,17,17)}
    }
}

final class ThemeTray:NSView {
    let choices=[ThemeSample(.journal,x:279),ThemeSample(.console,x:398)]
    var close:(()->Void)?
    override var isFlipped:Bool {true}
    override var acceptsFirstResponder:Bool {true}
    override var mouseDownCanMoveWindow:Bool {false}
    override init(frame:NSRect) {
        super.init(frame:frame)
        for b in choices {addSubview(b)}
        setAccessibilityLabel("面板主题")
        isHidden=true
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self)
        let card=WelcomeArt.rect(268,57,253,155,16)
        WelcomeArt.shadow(c,5,16,0.26){WelcomeArt.patch(c,card,color(p.paper))}
        WelcomeArt.outline(c,card,color(p.ink,0.18),1)
        WelcomeArt.textLine(c,"面板主题",284,77,14,p.ink,"Semibold",0)
        WelcomeArt.textLine(c,"Esc 收起",505,77,11,p.secondary,"Regular",1)
    }
    override func mouseDown(with event:NSEvent){
        if !NSRect(x:268,y:57,width:253,height:155).contains(convert(event.locationInWindow,from:nil)){close?()}
    }
    override func cancelOperation(_ sender:Any?){close?()}
    func handle(_ event:NSEvent)->Bool {
        guard !isHidden,event.modifierFlags.intersection([.command,.control,.option]).isEmpty else {return false}
        switch event.keyCode {
        case 53: close?()
        case 123,124,48:
            let i=choices.firstIndex(where:{$0 === window?.firstResponder}) ?? 0
            window?.makeFirstResponder(choices[1-i])
        case 36,76,49:
            choices.first(where:{$0 === window?.firstResponder})?.performClick(nil)
        default:return false
        }
        return true
    }
}
