// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit

private func rgb(_ value:Int,_ opacity:CGFloat=1)->NSColor {
    NSColor(srgbRed:CGFloat(value>>16)/255, green:CGFloat(value>>8 & 255)/255,
            blue:CGFloat(value & 255)/255, alpha:opacity)
}

private func dark(_ view:NSView)->Bool {
    view.effectiveAppearance.bestMatch(from:[.aqua,.darkAqua]) == .darkAqua
}

private func portrait()->Motion {
    var m=Motion()
    m.sit=1;m.napSide=1;m.napLook=0.06;m.yaw=0.92
    return m
}

class PanelButton:NSButton {
    private(set) var hover=false
    private var tracking:NSTrackingArea?
    var pressed:Bool {cell?.isHighlighted==true}
    override var isFlipped:Bool {true}
    override init(frame:NSRect) {
        super.init(frame:frame)
        wantsLayer=true
        isBordered=false
        setButtonType(.momentaryChange)
        focusRingType = .exterior
    }
    required init?(coder:NSCoder) {fatalError()}
    func choose(_ chosen:Bool) {
        state=chosen ? .on:.off
        setAccessibilityValue(chosen ? "已选择":"未选择")
        needsDisplay=true
    }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking {removeTrackingArea(tracking)}
        let area=NSTrackingArea(rect:bounds,options:[.mouseEnteredAndExited,.activeInKeyWindow,.inVisibleRect],owner:self)
        tracking=area;addTrackingArea(area)
    }
    private func lift(_ raised:Bool) {
        hover=raised;needsDisplay=true
        guard let layer else {return}
        let key="panel.hover"
        guard canAnimatePanel,isEnabled else {layer.removeAnimation(forKey:key);return}
        let a=CABasicAnimation(keyPath:"transform.translation.y")
        a.fromValue=layer.presentation()?.value(forKeyPath:"transform.translation.y") ?? 0
        a.toValue=raised ? (PanelInk(self).game ? 1:1.6):0
        a.duration=PanelInk(self).game ? 0.085:0.16
        a.timingFunction=CAMediaTimingFunction(name:.easeOut)
        a.isRemovedOnCompletion = !raised
        a.fillMode = .forwards
        layer.add(a,forKey:key)
    }
    override func mouseEntered(with event:NSEvent) {lift(true)}
    override func mouseExited(with event:NSEvent) {lift(false)}
    override func viewDidHide(){super.viewDidHide();lift(false)}
    override func mouseDown(with event:NSEvent){
        guard canAnimatePanel,isEnabled,let layer else {super.mouseDown(with:event);return}
        let game=PanelInk(self).game
        let key=game ? "transform.translation.y":"transform.scale"
        let down=CABasicAnimation(keyPath:key)
        down.fromValue=game ? 0:1;down.toValue=game ? -2:0.964
        down.duration=game ? 0.052:0.078
        down.fillMode = .forwards;down.isRemovedOnCompletion=false
        layer.add(down,forKey:"panel.press")
        super.mouseDown(with:event)
        let release=CAKeyframeAnimation(keyPath:key)
        let current=layer.presentation()?.value(forKeyPath:key) as? NSNumber
        layer.removeAnimation(forKey:"panel.press")
        guard canAnimatePanel else {return}
        release.values=game ? [current ?? -2,hover ? 1:0]:[current ?? 0.97,1.017,1]
        release.duration=game ? 0.085:0.22
        release.timingFunction=CAMediaTimingFunction(name:.easeOut)
        layer.add(release,forKey:"panel.release")
    }
    override func drawFocusRingMask() {
        NSBezierPath(roundedRect:bounds,xRadius:11,yRadius:11).fill()
    }
    func drawCard(_ c:CGContext,_ p:PanelInk) {
        let on=state == .on
        let depth:F=p.game ? (on ? 1.5:3.5):(on ? 2:1)
        let tile=WelcomeArt.rect(2,1+(p.game && on ? 2:0),bounds.width-4,bounds.height-(p.game ? 6:4),p.game ? 8:11)
        c.saveGState()
        c.translateBy(x:0.5,y:depth)
        WelcomeArt.patch(c,tile,color(on || p.game ? p.keyEdge:p.line))
        if p.game && !on {
            c.translateBy(x:0,y:-1.4)
            WelcomeArt.patch(c,tile,color(p.dim ? 0x516062:0xbac0ba))
        }
        c.restoreGState()
        WelcomeArt.patch(c,tile,color(on ? p.chosen:p.card))
        if hover || pressed {WelcomeArt.patch(c,tile,color(p.ink,pressed ? 0.10:0.045))}
        let strong=NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
        let edge=strong ? p.ink:(on ? p.edge:(p.game ? (p.dim ? p.line:p.ink):(hover ? p.secondary:p.line)))
        WelcomeArt.outline(c,tile,color(edge),on ? 1.65:(p.game ? 1.3:1))
    }
    func drawCheck(_ c:CGContext,_ p:PanelInk,_ x:F,_ y:F) {
        c.saveGState()
        WelcomeArt.patch(c,WelcomeArt.rect(x-7,y-7,14,14,p.game ? 3:7),color(p.primary))
        c.setLineCap(.round);c.setLineJoin(.round)
        c.addLines(between:[pt(x-3.1,y),pt(x-0.8,y+2.35),pt(x+3.4,y-2.2)])
        stroke(c,color(p.onPrimary),1.65)
        c.restoreGState()
    }
    func keyCap(_ c:CGContext,_ p:PanelInk,_ fill:Int) {
        let path=WelcomeArt.rect(2,1,bounds.width-5,bounds.height-6,p.game ? 7:11)
        c.saveGState()
        c.translateBy(x:p.game ? 0:1.6,y:3)
        WelcomeArt.patch(c,path,color(p.keyEdge))
        if p.game {
            c.translateBy(x:0,y:-1.5)
            WelcomeArt.patch(c,path,color(fill == p.button ? 0xbf5142:0xe3a24e))
        }
        c.restoreGState()
        WelcomeArt.patch(c,path,color(fill))
        WelcomeArt.outline(c,path,color(p.keyEdge),1.6)
        if hover || pressed {WelcomeArt.patch(c,path,color(pressed ? 0x000000:0xffffff,0.1))}
    }
}

// The thumbnails and the live preview share the desktop renderer.
final class ChoiceButton:PanelButton {
    enum Kind {
        case coat(Coat), mode(FollowMode), feed
    }
    let kind:Kind
    private let pose=portrait()
    init(_ kind:Kind,_ frame:NSRect) {
        self.kind=kind
        super.init(frame:frame)
        switch kind {
        case let .coat(coat): title=coat.title
        case let .mode(mode): title=mode.title+"，"+mode.hint
        case .feed: title="喂小鱼干"
        }
        setAccessibilityLabel(title)
    }
    required init?(coder:NSCoder) {fatalError()}
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self), selected=state == .on
        if case .feed=kind {
            keyCap(c,p,p.button)
            c.setLineJoin(.round)
            WelcomeArt.symbol(c,0,28,bounds.midY-2,p.buttonInk,0.95)
            WelcomeArt.textLine(c,title,74,bounds.midY-2,13,p.buttonInk,"Semibold")
            return
        }
        if case .coat=kind, selected && !p.game {
            c.translateBy(x:bounds.midX,y:bounds.midY)
            c.rotate(by:-0.043);c.scaleBy(x:0.965,y:0.965)
            c.translateBy(x:-bounds.midX,y:-bounds.midY)
        }
        drawCard(c,p)
        switch kind {
        case let .coat(coat):
            if p.game {
                let shape=WelcomeArt.rect(bounds.midX-26,7,52,48,6)
                WelcomeArt.clipTo(c,shape){
                    WelcomeArt.patch(c,shape,color(selected ? (p.dim ? 0x629489:0xffefae):(p.dim ? 0x455a60:0xddece9)))
                    c.translateBy(x:bounds.midX-7,y:51)
                    drawCat(c,pose,1,coat:coat)
                }
            } else {
                c.saveGState();c.translateBy(x:bounds.midX+4,y:37)
                drawCat(c,pose,0.79,coat:coat);c.restoreGState()
            }
            WelcomeArt.textLine(c,coat.title,bounds.midX,69,12,p.ink,selected ? "Semibold":"Medium")
            if selected {drawCheck(c,p,13,13)}
        case let .mode(mode):
            if selected {drawCheck(c,p,18,bounds.midY)}
            else {
                let ring=WelcomeArt.rect(11.75,bounds.midY-6.25,12.5,12.5,p.game ? 3:6.25)
                WelcomeArt.outline(c,ring,color(p.secondary,0.63),1)
            }
            WelcomeArt.textLine(c,mode.title,33,bounds.midY,13.5,p.ink,"Semibold",0)
            WelcomeArt.textLine(c,mode.hint,bounds.width-14,bounds.midY+0.5,11.5,p.secondary,"Regular",1)
        case .feed: break
        }
    }
}

// Keep AppKit's checkbox semantics, click handling and keyboard support.
// A sliding thumb and contrasting track convey state even without colour.
private final class PanelSwitch:PanelButton {
    private let transition=PanelTween()
    private(set) var progress:F=0
    private var destination:F=0
    override var state:NSControl.StateValue {
        didSet {
            // AppKit can update the cell before calling the action. Compare
            // the requested endpoint, including rapid reversals before tick 1.
            let end:F=state == .on ? 1:0
            if destination != end {destination=end;moveThumb()}
        }
    }
    init(_ y:F) {
        super.init(frame:NSRect(x:476,y:y-15,width:48,height:30))
        setButtonType(.switch)
        isBordered=false;title=""
    }
    required init?(coder:NSCoder) {fatalError()}
    func settle(){transition.finish()}
    private func moveThumb(){
        let end:F=state == .on ? 1:0,start=progress
        transition.start(self,seconds:PanelInk(self).game ? 0.12:0.205) { [weak self] t in
            self?.progress=mix(start,end,t);self?.needsDisplay=true
        }
    }
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self)
        let track=WelcomeArt.rect(2,3,44,24,p.game ? 6:12)
        WelcomeArt.patch(c,track,color(p.dim ? 0x686468:(p.game ? 0xafbdb5:0xc8b8a6)))
        WelcomeArt.patch(c,track,color(p.primary,progress))
        if hover || pressed {WelcomeArt.patch(c,track,color(p.ink,0.1))}
        if p.game || NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast {
            WelcomeArt.outline(c,track,color(p.ink),1.2)
        }
        let w:F=pressed ? 21:18
        WelcomeArt.shadow(c,1,2,0.23){
            let thumb=WelcomeArt.rect(5+(38-w)*progress,6,w,18,p.game ? 4:9)
            WelcomeArt.patch(c,thumb,color(p.dim && state == .on ? 0x2d2822:(p.game || state == .on ? p.gold:0xfffcf4)))
            if p.game {WelcomeArt.outline(c,thumb,color(p.keyEdge),1)}
        }
    }
}

// Leave hit testing, dragging and keyboard changes to the system slider.
// Use the actual thumb position, including at zero and full volume.
private final class VolumeCell:NSSliderCell {
    override func drawBar(inside rect:NSRect,flipped:Bool) {
        guard let view=controlView,let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(view)
        let bar=WelcomeArt.rect(rect.minX+5,rect.midY-2.5,rect.width-10,5,2.5)
        WelcomeArt.patch(c,bar,color(p.line))
        guard doubleValue>minValue else {return}
        WelcomeArt.clipTo(c,bar){
            let x=doubleValue>=maxValue ? rect.maxX:knobRect(flipped:flipped).midX
            c.setFillColor(color(p.primary))
            c.fill(CGRect(x:rect.minX,y:rect.midY-3,width:max(0,x-rect.minX),height:6))
        }
    }
    override func drawKnob(_ rect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let r:F=isHighlighted ? 8.5:7.5
        let knob=CGPath(ellipseIn:CGRect(x:rect.midX-r,y:rect.midY-r,width:r*2,height:r*2),transform:nil)
        WelcomeArt.shadow(c,0.7,1.6,0.22){WelcomeArt.patch(c,knob,color(0xffffff))}
        WelcomeArt.outline(c,knob,color(0x171519,0.22),0.65)
    }
}

private final class PortraitView:NSButton {
    override init(frame:NSRect) {
        super.init(frame:frame)
        title="";isBordered=false
        setButtonType(.momentaryChange)
        setAccessibilityLabel("试看小猫动作")
        toolTip="点一下，看看小猫呼吸和眨眼"
    }
    required init?(coder:NSCoder){fatalError()}
    override func resetCursorRects() {addCursorRect(bounds,cursor:.pointingHand)}

    override var isFlipped:Bool {true}
    var coat:Coat = .black {didSet{if oldValue != coat {needsDisplay=true}}}
    var pose=portrait()
    private let scaleMotion=PanelTween()
    private var shownScale:F=2.23
    var sizeIndex=1 {
        didSet {
            guard oldValue != sizeIndex else {return}
            let start=shownScale,end:F=[1.72,2.23,2.48][sizeIndex]
            scaleMotion.start(self,seconds:PanelInk(self).theme.duration){[weak self] t in
                self?.shownScale=mix(start,end,t);self?.needsDisplay=true
            }
        }
    }
    func settle(){scaleMotion.finish()}
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        c.saveGState();c.clip(to:bounds)
        // Ease the composition left while the fish lies beside the paws.
        let age=pose.life.time-pose.life.start
        let offset:F=pose.life.action == .snack ? ease(age/0.32)*(1-ease((age-1.85)/0.52)):0
        let zoom:F=shownScale
        c.translateBy(x:bounds.midX+12-14*offset,y:bounds.maxY-21-25*zoom)
        drawCat(c,pose,zoom,coat:coat)
        c.restoreGState()
    }
    func tick(_ dt:F,elapsed:F?=nil) {
        pose.clock+=dt
        pose.life.step(dt,idle:pose.clock,blocked:true)
        // Respond to the click straight away. The meal drives its own eyes.
        pose.eyelids=elapsed.map{ease(1-abs($0-0.42)/0.12)} ?? 0
        needsDisplay=true
    }
}

private final class FlippedPage:NSView {
    override var isFlipped:Bool {true}
}

private final class PanelBackdrop:NSView {
    var page:PanelPage = .appearance {
        didSet {if page != oldValue {needsDisplay=true}}
    }
    override var isFlipped:Bool {true}
    override func hitTest(_ point:NSPoint)->NSView? {nil}
    override func draw(_ rect:NSRect){
        if let c=NSGraphicsContext.current?.cgContext {PanelArt.draw(c,PanelInk(self),page)}
    }
}

private final class CoatAction:PanelButton {
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self),active=state == .on
        let box=WelcomeArt.rect(1,1,bounds.width-2,bounds.height-2,p.game ? 6:14)
        WelcomeArt.patch(c,box,color(active ? p.chosen:p.rail))
        if pressed || hover {WelcomeArt.patch(c,box,color(p.ink,pressed ? 0.12:0.06))}
        if tag==1 {
            WelcomeArt.textLine(c,active ? "✓ 我的猫":"我的猫",bounds.midX,bounds.midY,12,p.ink,"Semibold")
        } else {
            WelcomeArt.textLine(c,"花色定制",38,bounds.midY,12.5,p.ink,"Semibold")
            WelcomeArt.patch(c,WelcomeArt.rect(71,6,42,18,p.game ? 4:9),color(p.marker))
            WelcomeArt.textLine(c,"测试版",92,bounds.midY,10.5,p.markerInk,"Medium")
            c.setLineJoin(.round);c.setLineCap(.round)
            c.addLines(between:[pt(122,11),pt(126,15),pt(122,19)])
            stroke(c,color(p.secondary),1.5)
        }
    }
}

private final class DesktopButton:PanelButton {
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self)
        let box=WelcomeArt.rect(2,2,bounds.width-4,bounds.height-4,p.game ? 6:13)
        WelcomeArt.patch(c,box,color(p.rail))
        if pressed || hover {WelcomeArt.patch(c,box,color(p.ink,pressed ? 0.12:0.06))}
        let x=bounds.maxX-17,y=bounds.midY
        WelcomeArt.textLine(c,title,13,y,12.5,p.ink,"Medium",0)
        c.setLineCap(.round);c.setLineJoin(.round)
        c.addLines(between:[pt(x-3,y+1.5),pt(x,y-1.5),pt(x+3,y+1.5)])
        stroke(c,color(p.secondary),1.6)
    }
}

private final class CoverageOption:PanelButton {
    override func draw(_ dirtyRect:NSRect){
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self)
        drawCard(c,p)
        WelcomeArt.textLine(c,title,bounds.midX,bounds.midY-1,12,p.ink,state == .on ? "Semibold":"Medium")
    }
}

private final class DesktopTray:NSView {
    let choices=FullScreenRule.allCases.map{rule->CoverageOption in
        let b=CoverageOption(frame:NSRect(x:146+rule.rawValue*120,y:199,width:114,height:34))
        b.tag=rule.rawValue;b.title=rule.label;b.toolTip=rule.note
        b.setAccessibilityLabel("全屏隐藏，"+rule.label)
        return b
    }
    var selected=FullScreenRule.media {
        didSet {
            for b in choices {b.choose(b.tag==selected.rawValue)}
            needsDisplay=true
        }
    }
    let login=PanelSwitch(129)
    var close:(()->Void)?
    var note="" {didSet {needsDisplay=true}}
    override var isFlipped:Bool {true}
    override var acceptsFirstResponder:Bool {true}
    override var mouseDownCanMoveWindow:Bool {false}
    private let box=NSRect(x:127,y:62,width:394,height:184)
    override init(frame:NSRect) {
        super.init(frame:frame)
        isHidden=true
        login.setFrameOrigin(pt(453,114))
        login.setAccessibilityLabel("登录时启动")
        addSubview(login)
        for button in choices {addSubview(button)}
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let p=PanelInk(self)
        let card=WelcomeArt.rect(box.minX,box.minY,box.width,box.height,p.game ? 9:16)
        WelcomeArt.shadow(c,4,14,0.23){WelcomeArt.patch(c,card,color(p.paper))}
        WelcomeArt.outline(c,card,color(p.ink,p.game ? 0.7:0.20),1.2)
        WelcomeArt.textLine(c,"桌面偏好",148,85,15,p.ink,"Semibold",0)
        WelcomeArt.textLine(c,"Esc 收起",499,85,11,p.secondary,"Regular",1)
        WelcomeArt.textLine(c,"登录时启动",148,119,13,p.ink,"Semibold",0)
        WelcomeArt.textLine(c,note,148,140,12,p.secondary,"Regular",0)
        WelcomeArt.line(c,148,160,499,160,color(p.line),1)
        WelcomeArt.textLine(c,"全屏隐藏",148,180,13,p.ink,"Semibold",0)
        WelcomeArt.textLine(c,selected.note,499,181,11.5,p.secondary,"Regular",1)
    }
    override func mouseDown(with event:NSEvent){
        if !box.contains(convert(event.locationInWindow,from:nil)) {close?()}
    }
    override func cancelOperation(_ sender:Any?) {close?()}
    func handle(_ event:NSEvent)->Bool {
        guard !isHidden,event.modifierFlags.intersection([.command,.control,.option]).isEmpty else {return false}
        let controls:[NSButton]=[login]+choices
        switch event.keyCode {
        case 53: close?()
        case 48,123,124:
            let i=controls.firstIndex(where:{$0 === window?.firstResponder}) ?? 0
            let step=event.keyCode==123 || event.modifierFlags.contains(.shift) ? -1:1
            window?.makeFirstResponder(controls[(i+step+controls.count)%controls.count])
        case 36,76,49:
            controls.first(where:{$0 === window?.firstResponder})?.performClick(nil)
        default:return false
        }
        return true
    }
}


private final class SettingsSurface:NSView {
    weak var desktop:DesktopTray?
    weak var tray:ThemeTray?
    var refreshAppearance:(()->Void)?
    override func viewDidChangeEffectiveAppearance(){
        super.viewDidChangeEffectiveAppearance()
        refreshAppearance?()
    }
    var switchPage:((PanelPage)->Void)?
    override func performKeyEquivalent(with event:NSEvent)->Bool {
        if desktop?.handle(event)==true {return true}
        if tray?.handle(event)==true {return true}
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command &&
           event.charactersIgnoringModifiers=="w" {
            window?.performClose(nil)
            return true
        }
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
           let key=event.charactersIgnoringModifiers,let page=PanelPage.allCases.first(where:{$0.key==key}),let switchPage {
            switchPage(page)
            return true
        }
        return super.performKeyEquivalent(with:event)
    }
    override func cancelOperation(_ sender:Any?) {
        if let desktop,!desktop.isHidden {desktop.close?();return}
        if let tray,!tray.isHidden {tray.close?()} else {window?.performClose(nil)}
    }
    override var isFlipped:Bool {true}
}

// Scale the entire line together. Emoji use discrete font sizes on macOS.
private final class NameButton:PanelButton {
    override func draw(_ dirtyRect:NSRect) {
        let night=dark(self)
        let color=rgb(PanelInk(self).ink,pressed ? 0.6:1)
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        let game=PanelInk(self).game
        let base=NSFont.systemFont(ofSize:game ? 26:27,weight:game ? .heavy:.bold)
        let design:NSFontDescriptor.SystemDesign=game ? .monospaced:.rounded
        let face=base.fontDescriptor.withDesign(design).flatMap{NSFont(descriptor:$0,size:base.pointSize)} ?? base
        let name=NSAttributedString(string:title,attributes:[
            .font:face,.kern:game ? 1.2:0,.foregroundColor:color])
        let size=name.size()
        let scale=min(1,(bounds.width-35)/max(1,size.width))
        let w=ceil(size.width*scale),h=ceil(size.height*scale)
        let box=NSRect(x:0,y:floor((bounds.height-h)/2),width:w,height:h)
        c.saveGState()
        c.translateBy(x:box.minX,y:box.minY)
        c.scaleBy(x:scale,y:scale)
        if !game {
            let stripe=NSRect(x:0,y:size.height-11,width:size.width,height:8)
            rgb(night ? 0x9d6334:0xffd362).setFill()
            NSBezierPath(roundedRect:stripe,xRadius:4,yRadius:4).fill()
        }
        name.draw(at:.zero)
        c.restoreGState()
        let fill=rgb(night ? 0xffffff:0x342915,hover ? 0.15:0.065)
        oval(c,box.maxX+20,bounds.midY,23,23,fill.cgColor)
        let icon=NSImage(systemSymbolName:"pencil",accessibilityDescription:nil)?
            .withSymbolConfiguration(.init(paletteColors:[color.withAlphaComponent(0.72)]))
        icon?.draw(in:NSRect(x:box.maxX+12.5,y:bounds.midY-7.5,width:15,height:15),from:.zero,
                   operation:.sourceOver,fraction:1,respectFlipped:true,hints:nil)
    }
}

// Menu bar apps lack the usual Edit menu. Keep standard shortcuts local to
// the name editor and let AppKit handle the text input method and undo stack.
final class NameField:NSTextField {
    override func performKeyEquivalent(with event:NSEvent)->Bool {
        if let editor=currentEditor() as? NSTextView,
           event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command {
            switch event.charactersIgnoringModifiers {
            case "a":editor.selectAll(nil)
            case "c":editor.copy(nil)
            case "v":editor.pasteAsPlainText(nil)
            case "x":editor.cut(nil)
            case "z":editor.undoManager?.undo()
            default:return super.performKeyEquivalent(with:event)
            }
            return true
        }
        return super.performKeyEquivalent(with:event)
    }
}

final class CatSettings:NSWindowController,NSWindowDelegate,NSTextFieldDelegate {
    private let surface=SettingsSurface(frame:NSRect(x:0,y:0,width:548,height:458))
    private let backdrop=PanelBackdrop(frame:NSRect(x:0,y:0,width:548,height:458))
    private let palette=PaletteButton(frame:NSRect(x:487,y:16,width:36,height:36))
    private let tray=ThemeTray(frame:NSRect(x:0,y:0,width:548,height:458))
    private var labels=[NSTextField]()
    private var restoreEditor:NSRange?
    private var theme:PanelTheme {(window as? PanelWindow)?.theme ?? .journal}
    private let preferences=FlippedPage(frame:NSRect(x:0,y:0,width:548,height:458))
    private let interaction=FlippedPage(frame:NSRect(x:0,y:0,width:548,height:458))
    private let follow=FollowStage(frame:NSRect(x:38,y:66,width:472,height:132))
    private let replay=PlayButton(.follow,NSRect(x:218,y:199,width:112,height:34))
    private let desktop=DesktopTray(frame:NSRect(x:0,y:0,width:548,height:458))
    private let desktopButton=DesktopButton(frame:NSRect(x:411,y:259,width:112,height:30))
    private let tapSwitch=PanelSwitch(382),liftSwitch=PanelSwitch(382)
    private let soundHint=NSTextField(labelWithString:"喵叫、轻拍和呼噜声等")
    private let percent=NSTextField(labelWithString:"")
    private let play=Playground()
    private let tabs=PlayTabs()
    private let preview=PortraitView(frame:NSRect(x:42,y:50,width:268,height:196))
    private let caption=NSTextField(labelWithString:"")
    private let snack=ChoiceButton(.feed,NSRect(x:315,y:162,width:126,height:42))
    private var timer:Timer?
    private var lastFrame:TimeInterval=0
    // Only a click can create a session. The timer is absent while paused.
    private var previewTime:F?
    private var pauseAt:TimeInterval?
    private var panelTracking:NSTrackingArea?
    private weak var app:Companion?
    private var coats=[ChoiceButton](),modes=[ChoiceButton]()
    private(set) var studio:CoatStudio?
    private let customize=CoatAction(frame:NSRect(x:386,y:260,width:138,height:30))
    private let mine=CoatAction(frame:NSRect(x:297,y:260,width:84,height:30))
    private let sizeControl=PanelStrip(294,406,34,[(.size(0),74),(.size(1),74),(.size(2),74)])
    private let wheel=PanelSwitch(382)
    private let soundSwitch=PanelSwitch(426)
    private let volumeSlider=NSSlider(frame:.zero)
    private let listen=PlayButton(.listen,NSRect(x:382,y:410,width:76,height:32))
    private let heading=NameButton(frame:.zero)
    private let nameField=NameField(frame:.zero)
    private let cancelName=NSButton(frame:.zero),acceptName=NSButton(frame:.zero)

    init(_ owner:Companion) {
        app=owner
        let window=PanelWindow(contentRect:surface.bounds,styleMask:[.titled,.closable,.fullSizeContentView],
                            backing:.buffered,defer:false)
        window.theme=PanelTheme.read(owner.prefs)
        super.init(window:window)
        window.title=Brand.name+" 控制面板"
        window.titlebarAppearsTransparent=true;window.titleVisibility = .hidden
        window.titlebarSeparatorStyle = .none
        window.isReleasedWhenClosed=false;window.isMovableByWindowBackground=true
        window.collectionBehavior=[.moveToActiveSpace,.fullScreenAuxiliary]
        window.contentView=surface
        window.delegate=self
        window.center()
        if !owner.check {_=window.setFrameAutosaveName("PointerCatPreferences")}
        window.setContentSize(NSSize(width:548,height:458))
        surface.wantsLayer=true
        for v in [backdrop,preferences,interaction,play,tabs,tray] as [NSView] {v.wantsLayer=true}
        surface.addSubview(backdrop)
        surface.addSubview(preferences)
        surface.addSubview(interaction);interaction.isHidden=true
        play.sounds=owner.sounds
        surface.addSubview(play);play.isHidden=true
        surface.addSubview(tabs)
        palette.title="面板主题";palette.target=self;palette.action=#selector(showThemes)
        palette.setAccessibilityLabel("切换面板主题")
        surface.addSubview(palette)
        desktop.wantsLayer=true
        surface.addSubview(desktop);surface.desktop=desktop
        desktop.close={ [weak self] in self?.dismissDesktop() }
        desktop.login.target=self;desktop.login.action=#selector(changeLogin)
        for b in desktop.choices {b.target=self;b.action=#selector(selectCoverage(_:))}
        desktopButton.title="登录与全屏"
        desktopButton.setAccessibilityLabel("登录与全屏")
        desktopButton.target=self;desktopButton.action=#selector(showDesktop)
        interaction.addSubview(desktopButton)
        surface.addSubview(tray);surface.tray=tray
        tray.close={ [weak self] in self?.dismissThemes() }
        for button in tray.choices {button.target=self;button.action=#selector(pickTheme(_:))}
        for b in tabs.buttons {b.target=self;b.action=#selector(selectTab(_:))}
        surface.switchPage={ [weak self] page in self?.showPage(page) }
        heading.frame=NSRect(x:317,y:81,width:207,height:43)
        heading.isBordered=false
        heading.toolTip="修改猫咪的名字"
        heading.target=self;heading.action=#selector(editName)
        preferences.addSubview(heading)
        nameField.frame=NSRect(x:325,y:87,width:169,height:30)
        nameField.alignment = .center;nameField.font = .systemFont(ofSize:16,weight:.medium)
        nameField.bezelStyle = .roundedBezel;nameField.controlSize = .large
        nameField.usesSingleLineMode=true
        nameField.placeholderString=PetName.fallback
        nameField.setAccessibilityLabel("猫咪的名字")
        nameField.delegate=self;nameField.isHidden=true
        preferences.addSubview(nameField)
        for (button,x,symbol,hint,action) in [
            (cancelName,294,"xmark.circle.fill","取消改名",#selector(discardName)),
            (acceptName,495,"checkmark.circle.fill","保存名字",#selector(saveName))] {
            button.frame=NSRect(x:x,y:87,width:30,height:30)
            button.image=NSImage(systemSymbolName:symbol,accessibilityDescription:hint)
            button.contentTintColor=NSColor(name:nil) {appearance in
                let night=appearance.bestMatch(from:[.aqua,.darkAqua]) == .darkAqua
                return symbol.hasPrefix("check") ? rgb(night ? 0xffd386:0x272420):rgb(night ? 0xc8c6c1:0x827d76)
            }
            button.symbolConfiguration=NSImage.SymbolConfiguration(pointSize:19,weight:.medium)
            button.title="";button.toolTip=hint;button.isBordered=false;button.isHidden=true
            button.setAccessibilityLabel(hint);button.target=self;button.action=action
            preferences.addSubview(button)
        }
        caption.frame=NSRect(x:316,y:125,width:214,height:22)
        preferences.addSubview(caption)
        preview.target=self;preview.action=#selector(watchPortrait)
        preferences.addSubview(preview)
        let area=NSTrackingArea(rect:.zero,options:[.mouseEnteredAndExited,.activeAlways,.inVisibleRect],owner:self)
        panelTracking=area
        surface.addTrackingArea(area)
        snack.target=self;snack.action=#selector(feed)
        snack.toolTip="预览吃鱼动作。桌面上按鼠标中键喂鱼。"
        preferences.addSubview(snack)

        func title(_ parent:NSView,_ text:String,_ y:F) {
            let view=NSTextField(labelWithString:text)
            labels.append(view)
            view.frame=NSRect(x:26,y:y,width:150,height:22)
            view.font = .systemFont(ofSize:14,weight:.semibold)
            parent.addSubview(view)
        }
        title(preferences,"花色",265)
        customize.title="花色定制（测试版）"
        customize.toolTip="选一张照片，或自己捏一只"
        customize.target=self;customize.action=#selector(openStudio)
        mine.title="我的猫";mine.tag=1;mine.isHidden=true
        mine.toolTip="换回上次定制的小猫"
        mine.target=self;mine.action=#selector(useMine)
        for button in [mine,customize] {
            button.setAccessibilityLabel(button.title)
            preferences.addSubview(button)
        }
        for (i,coat) in Coat.allCases.enumerated() {
            let frame=NSRect(x:25+i*84,y:295,width:78,height:87)
            let button=ChoiceButton(.coat(coat),frame)
            button.tag=i;button.target=self;button.action=#selector(setCoat(_:))
            preferences.addSubview(button);coats.append(button)
        }
        title(preferences,"显示大小",413)
        for b in sizeControl.buttons {b.target=self;b.action=#selector(resizeCat(_:))}
        sizeControl.setAccessibilityLabel("显示大小")
        preferences.addSubview(sizeControl)

        interaction.addSubview(follow)
        replay.target=self;replay.action=#selector(previewFollow)
        replay.toolTip="播放一次当前模式的跟随演示"
        interaction.addSubview(replay)
        title(interaction,"跟随模式",265)
        for (i,mode) in FollowMode.allCases.enumerated() {
            let button=ChoiceButton(.mode(mode),NSRect(x:25+i*168,y:295,width:162,height:47))
            button.tag=i;button.target=self;button.action=#selector(setMode(_:))
            interaction.addSubview(button);modes.append(button)
        }
        let options:[(String,PanelSwitch,Selector,String)]=[
            ("点击跺脚",tapSwitch,#selector(toggleTap),"轻点左键或右键，用对应的前爪跺地"),
            ("拖拎甩出",liftSwitch,#selector(toggleLift),"按住拖动拎起，快速甩动后松手扔出"),
            ("滚轮打滚",wheel,#selector(toggleWheel),"上滚向左，下滚向右。关闭后仍可按中键喂鱼")]
        for (index,option) in options.enumerated() {
            let (name,control,action,help)=option
            let x=26+F(index)*179
            title(interaction,name,372)
            labels.last?.frame=NSRect(x:x,y:372,width:92,height:22)
            control.setFrameOrigin(pt(x+92,367))
            control.target=self;control.action=action
            control.toolTip=help;control.setAccessibilityLabel(name)
            control.setAccessibilityHelp(help)
            interaction.addSubview(control)
        }
        title(interaction,"互动音效",416)
        soundHint.frame=NSRect(x:103,y:418,width:272,height:20)
        soundHint.font = .systemFont(ofSize:12)
        interaction.addSubview(soundHint)
        volumeSlider.cell=VolumeCell()
        volumeSlider.minValue=0;volumeSlider.maxValue=100
        volumeSlider.frame=NSRect(x:105,y:411,width:214,height:29)
        volumeSlider.target=self;volumeSlider.action=#selector(changeVolume)
        volumeSlider.isContinuous=true
        volumeSlider.setAccessibilityLabel("互动音量")
        interaction.addSubview(volumeSlider)
        percent.frame=NSRect(x:326,y:417,width:44,height:20)
        percent.font = .monospacedDigitSystemFont(ofSize:12,weight:.regular)
        percent.alignment = .center
        interaction.addSubview(percent)
        listen.target=self;listen.action=#selector(audition)
        listen.setAccessibilityLabel("试听拎起来的猫叫")
        interaction.addSubview(listen)
        soundSwitch.target=self;soundSwitch.action=#selector(toggleSounds)
        soundSwitch.setAccessibilityLabel("互动音效")
        soundSwitch.toolTip="开启轻拍、拎起、落地、打滚、吃鱼和入睡音效"
        interaction.addSubview(soundSwitch)
        sync()
        surface.refreshAppearance={ [weak self] in self?.refreshTheme(animated:false) }
        refreshTheme(animated:false)
    }
    required init?(coder:NSCoder) {fatalError("Use init(_:)" )}
    @objc private func showThemes(){
        guard let app,tray.isHidden else {dismissThemes();return}
        restoreEditor=nameField.currentEditor()?.selectedRange
        for button in tray.choices {
            button.coat=app.canvas.coat
            button.choose(button.theme==theme)
        }
        tray.isHidden=false;tray.needsDisplay=true
        tray.panelEntrance(theme)
        window?.makeFirstResponder(tray.choices.first(where:{$0.theme==theme}))
        palette.setAccessibilityExpanded(true)
    }
    private func refreshDesktop(){
        guard let app,!desktop.isHidden else {return}
        desktop.selected=app.fullScreenRule
        let service=app.loginPreference
        desktop.note=service.hint
        desktop.login.state=service.status == .enabled ? .on:.off
        desktop.login.toolTip=desktop.note
        desktop.login.setAccessibilityHelp(desktop.note)
    }
    @objc private func selectCoverage(_ button:NSButton){
        guard let rule=FullScreenRule(rawValue:button.tag) else {return}
        app?.setFullScreenRule(rule);desktop.selected=rule
    }
    @objc private func showDesktop(){
        dismissThemes()
        desktop.isHidden=false;refreshDesktop();desktop.panelEntrance(theme)
        desktopButton.setAccessibilityExpanded(true)
        window?.makeFirstResponder(desktop.login)
    }
    private func dismissDesktop(){
        guard !desktop.isHidden else {return}
        desktop.isHidden=true;desktopButton.setAccessibilityExpanded(false)
        window?.makeFirstResponder(desktopButton)
    }
    @objc private func changeLogin(){
        do {try app?.loginPreference.toggle();refreshDesktop()}
        catch {
            refreshDesktop()
            if let window {
                let alert=NSAlert()
                alert.messageText="登录启动设置未更改"
                alert.informativeText="请检查系统设置中的登录项。\n"+error.localizedDescription
                alert.beginSheetModal(for:window)
            }
        }
    }
    // Pause the clocks themselves while covered. Preserve the current frame,
    // and never start a new session just because the panel became visible.
    func windowDidChangeOcclusionState(_ notification:Notification) {
        let visible=window?.occlusionState.contains(.visible)==true
        follow.updateVisibility(visible)
        play.updateVisibility(visible)
        if visible {startPortraitTimer()} else {pausePortraitTimer()}
    }
    func windowDidBecomeKey(_ notification:Notification){
        refreshDesktop()
        resumePortrait()
    }
    override func mouseEntered(with event:NSEvent) {
        if event.trackingArea===panelTracking {resumePortrait()}
        else {super.mouseEntered(with:event)}
    }
    override func mouseExited(with event:NSEvent) {
        if event.trackingArea===panelTracking {leavePortrait()}
        else {super.mouseExited(with:event)}
    }
    private func dismissThemes(){
        guard !tray.isHidden else {return}
        tray.isHidden=true
        palette.setAccessibilityExpanded(false)
        if let range=restoreEditor,!nameField.isHidden {
            window?.makeFirstResponder(nameField)
            let n=(nameField.stringValue as NSString).length
            if NSMaxRange(range)<=n {nameField.currentEditor()?.selectedRange=range}
        } else {window?.makeFirstResponder(palette)}
        restoreEditor=nil
    }
    @objc private func pickTheme(_ button:ThemeSample){
        guard !tray.isHidden,let w=window as? PanelWindow else {return}
        dismissThemes()
        guard w.theme != button.theme else {return}
        w.theme=button.theme
        app?.prefs.set(w.theme.rawValue,forKey:PanelTheme.key)
        refreshTheme(animated:true)
    }
    private func refreshTheme(animated:Bool){
        let p=PanelInk(surface)
        let duration=p.game ? 0.19:0.27
        // Crossfade static chrome only. The pose, playback clocks, text
        // editor and desktop overlay remain owned by the original views.
        func invalidate(_ view:NSView){
            if view is PortraitView || view is FollowStage || view === tray {return}
            if animated && view.canAnimatePanel &&
               (view===backdrop || view is PanelButton || view is PanelStrip || view is NSTextField) {
                let fade=CATransition()
                fade.type = .fade;fade.duration=duration
                fade.timingFunction=CAMediaTimingFunction(name:.easeInEaseOut)
                view.layer?.add(fade,forKey:"theme")
            }
            view.needsDisplay=true
            for child in view.subviews where !(view is NSControl) {invalidate(child)}
        }
        for label in labels {
            var box=label.frame
            if box.minY==265 {box.origin.x=p.game ? 40:26}
            label.frame=box;label.textColor=rgb(p.ink)
            label.font = .systemFont(ofSize:14,weight:p.game ? .bold:.semibold)
        }
        for v in [soundHint,caption,percent] {v.textColor=rgb(p.secondary)}
        percent.font = p.game ? .monospacedSystemFont(ofSize:12,weight:.semibold):
                               .monospacedDigitSystemFont(ofSize:12,weight:.regular)
        play.refreshTheme()
        palette.toolTip="切换面板主题 · "+theme.title
        palette.setAccessibilityValue(theme.title)
        tabs.settle();sizeControl.settle()
        invalidate(surface)
    }
    func windowDidResignKey(_ notification:Notification) {
        leavePortrait()
        if !tray.isHidden {dismissThemes()}
        dismissDesktop()
    }
    func sync() {
        guard let app else {return}
        let coat=app.canvas.coat, mode=app.canvas.motion.mode
        preview.coat=coat
        preview.sizeIndex=app.sizeIndex
        follow.coat=coat
        if !interaction.isHidden && follow.pose.mode != mode {follow.showFrame(mode)}
        tapSwitch.state=app.tapEnabled ? .on:.off
        liftSwitch.state=app.liftEnabled ? .on:.off
        play.sync(coat:coat,name:app.petName,wheel:app.wheelEnabled,tap:app.tapEnabled,lift:app.liftEnabled)
        reflectName()
        for button in coats {button.choose(Coat.allCases[button.tag]==coat)}
        mine.isHidden=app.myCat == nil
        mine.choose(coat.design != nil)
        for button in modes {button.choose(FollowMode.allCases[button.tag]==mode)}
        sizeControl.select(app.sizeIndex)
        wheel.state=app.wheelEnabled ? .on:.off
        soundSwitch.state=app.sounds.enabled ? .on:.off
        volumeSlider.isEnabled=app.sounds.enabled
        volumeSlider.doubleValue=100*app.sounds.volume
        syncAudioControls()
    }
    private func syncAudioControls() {
        percent.stringValue=String(volumeSlider.integerValue)+"%"
        volumeSlider.toolTip="音量 "+percent.stringValue
        soundHint.isHidden=volumeSlider.isEnabled
        percent.isHidden = !volumeSlider.isEnabled
        volumeSlider.isHidden = !volumeSlider.isEnabled
        listen.isHidden = !volumeSlider.isEnabled
        listen.isEnabled=app?.sounds.audible == true
        listen.toolTip=listen.isEnabled ? "试听拎起时的猫叫":"开启互动音效并调高音量后试听"
    }
    @objc private func toggleSounds(){app?.switchSounds()}
    @objc private func audition(){app?.sounds.preview()}
    @objc private func changeVolume(){
        app?.sounds.setVolume(volumeSlider.doubleValue/100)
        syncAudioControls()
    }
    private func reflectName() {
        guard let app else {return}
        heading.title=app.petName
        heading.setAccessibilityLabel("修改猫咪的名字，当前叫"+app.petName)
        heading.toolTip="修改名字 · "+app.petName
        heading.needsDisplay=true
        if nameField.isHidden {
            caption.font = .systemFont(ofSize:13,weight:.medium)
            caption.stringValue=app.canvas.coat.title+"  ·  "+app.canvas.motion.mode.title+"  ·  点猫试看"
        } else {
            let valid=PetName.normalized(nameField.stringValue).count<=PetName.limit
            caption.font = .systemFont(ofSize:11.5,weight:.medium)
            caption.stringValue=valid ? "最多 \(PetName.limit) 个字，留空恢复「\(PetName.fallback)」":"名字太长，请缩短到 \(PetName.limit) 个字以内"
            acceptName.isEnabled=valid
        }
    }
    @objc private func editName() {
        nameField.stringValue=app?.petName ?? ""
        heading.isHidden=true
        nameField.isHidden=false;cancelName.isHidden=false;acceptName.isHidden=false
        reflectName()
        window?.makeFirstResponder(nameField)
        nameField.selectText(nil)
    }
    @objc private func discardName() {
        window?.makeFirstResponder(nil)
        heading.isHidden=false
        nameField.isHidden=true;cancelName.isHidden=true;acceptName.isHidden=true
        nameField.stringValue=""
        reflectName()
    }
    @objc private func saveName() {
        // Never truncate a composed character or commit partial IME input.
        if let text=nameField.currentEditor() as? NSTextView,text.hasMarkedText() {text.unmarkText()}
        let name=PetName.normalized(nameField.stringValue)
        guard name.count<=PetName.limit else {reflectName();return}
        app?.rename(name)
        discardName()
    }
    func controlTextDidChange(_ note:Notification) {reflectName()}
    func control(_ control:NSControl,textView:NSTextView,doCommandBy action:Selector)->Bool {
        guard control === nameField,!textView.hasMarkedText() else {return false}
        if action == #selector(NSResponder.insertNewline(_:)) {saveName();return true}
        if action == #selector(NSResponder.cancelOperation(_:)) {discardName();return true}
        return false
    }
    @objc private func useMine() {
        if let design=app?.myCat {app?.setCoat(.custom(design))}
    }
    @objc private func openStudio() {
        if let studio {studio.present();return}
        guard let app,let window else {return}
        guard let editor=CoatStudio(app,parent:window) else {
            let alert=NSAlert()
            alert.messageText="花色定制资源缺失"
            alert.informativeText="请重新安装完整的 Mewtip。现有花色已保留。"
            alert.beginSheetModal(for:window)
            return
        }
        studio=editor
        editor.onClose={ [weak self] in
            self?.studio=nil
            self?.present()
        }
        editor.present()
    }
    @objc private func setCoat(_ sender:ChoiceButton) {app?.setCoat(Coat.allCases[sender.tag])}
    @objc private func setMode(_ sender:ChoiceButton) {
        let mode=FollowMode.allCases[sender.tag]
        if app?.canvas.motion.mode != mode {app?.selectMode(mode)}
    }
    @objc private func resizeCat(_ sender:PlayButton) {
        app?.resize(sender.tag)
    }
    @objc private func toggleTap() {app?.switchTap()}
    @objc private func toggleLift() {app?.switchLift()}
    @objc private func toggleWheel() {app?.switchWheel()}
    @objc private func watchPortrait() {
        guard !preferences.isHidden,window?.isVisible==true,!preview.pose.life.eating else {return}
        if previewTime==nil {previewTime=0}
        resumePortrait()
    }
    @objc private func feed() {
        guard !preferences.isHidden,window?.isVisible==true,!preview.pose.life.eating else {return}
        // Food replaces the ordinary preview and always finishes on its own.
        previewTime=nil;pauseAt=nil
        preview.pose.life.offerSnack(at:preview.pose.clock,delay:0.18)
        startPortraitTimer()
    }
    @objc private func selectTab(_ sender:PlayButton) {
        if case let .tab(page)=sender.purpose {showPage(page)}
    }
    @objc private func previewFollow(){
        guard let app,!interaction.isHidden else {return}
        follow.replay(app.canvas.motion.mode)
    }
    private func showPage(_ page:PanelPage) {
        let target:NSView
        switch page {
        case .appearance:target=preferences
        case .interaction:target=interaction
        case .play:target=play
        }
        dismissThemes()
        dismissDesktop()
        let changed=target.isHidden
        if changed {
            app?.sounds.stop()
            window?.makeFirstResponder(nil)
            if page == .play {play.showFrame(play.active,time:play.active.keyTime)}
        }
        preferences.isHidden=page != .appearance
        interaction.isHidden=page != .interaction
        play.isHidden=page != .play
        backdrop.page=page
        tabs.select(page.rawValue)
        if changed {target.panelEntrance(theme)}
        if page != .play {play.stop()}
        if page != .interaction {follow.stop()}
        if page != .appearance {stopPortrait()}
        if changed && page == .interaction,let app {follow.showFrame(app.canvas.motion.mode)}
        window?.recalculateKeyViewLoop()
    }
    func recoverPosition(){
        guard let window,!window.isMiniaturized else {return}
        let fitted=fittedPanel(window.frame,areas:NSScreen.screens.map{$0.visibleFrame},mouse:NSEvent.mouseLocation)
        if window.frame.origin != fitted.origin {window.setFrameOrigin(fitted.origin)}
    }
    func present() {
        // Reopening a visible panel should preserve its tab, animation
        // and any in-progress nickname edit.
        let existing=window?.isVisible==true || window?.isMiniaturized==true
        if !existing {sync();showPage(.appearance)}
        if app?.check != true {NSApp.activate()}
        if window?.isMiniaturized==true {window?.deminiaturize(nil)}
        recoverPosition()
        window?.makeKeyAndOrderFront(nil)
        if existing {resumePortrait()}
    }
    private func leavePortrait() {
        guard previewTime != nil,pauseAt==nil else {return}
        pauseAt=ProcessInfo.processInfo.systemUptime+3
    }
    private func resumePortrait() {
        guard previewTime != nil else {return}
        pauseAt=nil
        startPortraitTimer()
    }
    private func pausePortraitTimer() {
        timer?.invalidate();timer=nil
    }
    private func stopPortrait(reset:Bool=true) {
        pausePortraitTimer()
        previewTime=nil;pauseAt=nil
        if reset {preview.pose=portrait();preview.needsDisplay=true}
    }
    private func startPortraitTimer() {
        let now=ProcessInfo.processInfo.systemUptime
        guard timer==nil,!preferences.isHidden,let window,window.isVisible,
              window.occlusionState.contains(.visible),
              previewTime != nil || preview.pose.life.eating else {return}
        // An elapsed leave deadline stays in force until reentry or activation.
        if let pauseAt,now>=pauseAt {return}
        lastFrame=now
        let t=Timer(timeInterval:1.0/60,repeats:true){[weak self] timer in
            guard let self else {timer.invalidate();return}
            self.advancePortrait(ProcessInfo.processInfo.systemUptime)
        }
        timer=t;RunLoop.main.add(t,forMode:.common)
    }
    private func advancePortrait(_ now:TimeInterval) {
        guard timer != nil else {return}
        guard let window,window.isVisible,!preferences.isHidden else {stopPortrait();return}
        if !window.occlusionState.contains(.visible) || (pauseAt.map{now >= $0} ?? false) {
            pausePortraitTimer()
            return
        }
        let eating=preview.pose.life.eating
        if !eating && now-lastFrame<1.0/32 {return}
        let dt=min(0.05,now-lastFrame)
        lastFrame=now
        if let progress=previewTime {
            // One short preview only. With reduced motion, limit it to a blink.
            let elapsed=progress+dt
            previewTime=elapsed
            if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                preview.pose.eyelids=ease(1-abs(elapsed-0.42)/0.12)
                preview.needsDisplay=true
                if elapsed>=0.60 {stopPortrait(reset:false)}
            } else {
                preview.tick(dt,elapsed:elapsed)
                if elapsed>=4.7 {stopPortrait(reset:false)}
            }
        } else if eating {
            let before=app?.sounds.audible==true ? SoundFrame(preview.pose):nil
            preview.tick(dt)
            if let before {app?.sounds.advance(from:before,to:preview.pose)}
            if !preview.pose.life.eating {stopPortrait(reset:false)}
        } else {stopPortrait(reset:false)}
    }
    func windowWillClose(_ notification:Notification) {
        dismissThemes();dismissDesktop()
        tabs.settle();sizeControl.settle();preview.settle()
        tapSwitch.settle();liftSwitch.settle();wheel.settle();soundSwitch.settle()
        app?.sounds.stop()
        if !nameField.isHidden {discardName()}
        play.stop();follow.stop()
        stopPortrait()
    }
}

// The self-check uses isolated preferences and real AppKit controls.
extension CatSettings {
    private func checkCustomizedCoat(_ owner:Companion) {
        precondition(owner.check && mine.isHidden && Bundle.main.url(forResource:"Studio",withExtension:"html") != nil)
        let sample = ##"{"id":2,"eye":"#DDA112","base":"#FFFCF4","er":"#552E10","marks":[{"where":"face","x":-7,"y":-5,"r":5,"c":"#24232B","shape":"puff"}],"features":{"socks":{"on":true,"mask":2,"color":"#452918","cut":"sock"}},"image":"discard"}"##
        let design=CustomCoat(data:Data(sample.utf8))!
        precondition(!String(decoding:design.data,as:UTF8.self).contains("discard"))
        precondition(design.sock(3,0) != nil && design.sock(2,0) == nil)
        precondition(CustomCoat(data:Data(sample.replacingOccurrences(of:"puff",with:"unknown").utf8))==nil)
        precondition(CustomCoat(data:Data(sample.replacingOccurrences(of:"#DDA112",with:"invalid").utf8))==nil)
        let old=owner.canvas.coat
        owner.setCoat(.custom(design))
        precondition(!mine.isHidden && mine.state == .on && preview.coat == .custom(design))
        precondition(follow.coat == preview.coat && play.coat == preview.coat && owner.savedChoices(reload:true).coat == preview.coat)
        precondition(!coats.contains(where:{$0.state == .on}))
        coats[0].performClick(nil)
        precondition(owner.canvas.coat == .black && mine.state == .off && !mine.isHidden)
        mine.performClick(nil)
        precondition(owner.canvas.coat == .custom(design))
        owner.prefs.removeObject(forKey:CustomCoat.key)
        precondition(owner.savedChoices(reload:true).coat == .black)
        owner.myCat=nil
        owner.setCoat(old)
        precondition(mine.isHidden)
        print("Custom coat passed: saved design only, live views, preset return and missing data fallback")
    }
    func checkControls(_ owner:Companion,export folder:String?) {
        // --check does not activate the app. Make visibility a verified
        // test condition before expecting any enabled animation clocks.
        func exposePanel() {
            guard let w=window else {exit(60)}
            w.orderFrontRegardless()
            w.displayIfNeeded()
            CATransaction.flush()
            let deadline=Date().addingTimeInterval(1.2)
            repeat {
                RunLoop.main.run(until:Date().addingTimeInterval(0.016))
            } while !w.occlusionState.contains(.visible) && Date()<deadline
            guard w.occlusionState.contains(.visible) else {
                print("Test panel could not be exposed");exit(96)
            }
        }
        func capture(_ name:String,_ appearance:NSAppearance.Name) {
            guard let folder else {return}
            tabs.settle();sizeControl.settle();preview.settle()
            window?.appearance=NSAppearance(named:appearance)
            surface.appearance=window?.appearance
            precondition(labels.first?.textColor==rgb(PanelInk(surface).ink))
            surface.effectiveAppearance.performAsCurrentDrawingAppearance {
                surface.layoutSubtreeIfNeeded()
                guard let rep=surface.bitmapImageRepForCachingDisplay(in:surface.bounds) else {exit(14)}
                surface.cacheDisplay(in:surface.bounds,to:rep)
                guard let data=rep.representation(using:.png,properties:[:]) else {exit(14)}
                do {try data.write(to:URL(fileURLWithPath:folder).appendingPathComponent(name+".png"))}
                catch {print(error);exit(14)}
            }
        }
        guard coats.count==6, owner.canvas.coat == .black,owner.canvas.scale==owner.scales[1] else {exit(11)}
        owner.selectMode(.regular)
        guard heading.title==PetName.fallback,owner.petName==PetName.fallback else {exit(15)}
        present()
        window?.displayIfNeeded()
        RunLoop.main.run(until:Date().addingTimeInterval(0.18))
        func openTray() {
            guard tray.isHidden else {exit(92)}
            palette.performClick(nil)
            precondition(!tray.isHidden && tray.choices.filter{$0.state == .on}.count==1)
            for option in tray.choices {checkHit(option)}
        }
        func pick(_ chosen:PanelTheme){
            if tray.isHidden {openTray()}
            tray.choices.first(where:{$0.theme==chosen})!.performClick(nil)
            precondition(tray.isHidden && theme==chosen)
            precondition(PanelTheme.read(owner.prefs)==chosen)
        }
        precondition(theme == .journal && owner.prefs.object(forKey:PanelTheme.key)==nil)
        checkHit(palette)
        checkHit(preview)
        precondition(timer==nil && previewTime==nil && preview.pose.clock==0)
        resumePortrait()
        precondition(timer==nil)
        capture("settings",.aqua)
        owner.rename("豆包")
        capture("appearance",.aqua)
        capture("appearance-dark",.darkAqua)
        func trayKey(_ code:UInt16) {
            guard let w=window,let event=NSEvent.keyEvent(with:.keyDown,location:.zero,
                modifierFlags:[],timestamp:0,windowNumber:w.windowNumber,context:nil,
                characters:"",charactersIgnoringModifiers:"",isARepeat:false,keyCode:code)
                else {exit(91)}
            precondition(surface.performKeyEquivalent(with:event))
        }
        openTray();capture("themes",.aqua)
        trayKey(53)
        precondition(tray.isHidden && window?.isVisible==true && theme == .journal)
        openTray()
        precondition(window?.firstResponder===tray.choices[0])
        trayKey(124)
        precondition(window?.firstResponder===tray.choices[1])
        trayKey(36)
        precondition(tray.isHidden && theme == .console)
        precondition(owner.prefs.string(forKey:PanelTheme.key)=="console")
        precondition(CatSettings(owner).theme == .console)
        capture("console-appearance",.aqua)
        capture("console-dark",.darkAqua)
        openTray();capture("console-themes",.aqua);pick(.journal)
        print("Theme default, palette and sample hit tests, cancel, persistence in a new controller passed")
        owner.rename("")
        tabs.interaction.performClick(nil)
        guard preferences.isHidden,play.isHidden,!interaction.isHidden,timer==nil,
              tabs.interaction.state == .on,volumeSlider.isHidden,listen.isHidden else {exit(78)}
        let sampleClock=follow.pose.clock
        tabs.interaction.performClick(nil)
        guard !follow.playing && sampleClock>0 && follow.pose.clock==sampleClock else {exit(79)}
        replay.performClick(nil)
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            precondition(follow.playing)
            follow.advance(to:0.3)
            let clock=follow.pose.clock
            tabs.interaction.performClick(nil)
            precondition(follow.playing && follow.pose.clock>=clock)
        }
        follow.replay(.regular,reduce:true)
        guard !follow.playing,follow.pose.mode == .regular else {exit(80)}
        capture("interaction",.aqua);capture("interaction-dark",.darkAqua)
        precondition(soundSwitch.state == .off && !listen.isEnabled && !volumeSlider.isEnabled && !soundHint.isHidden)
        soundSwitch.performClick(nil)
        precondition(soundSwitch.state == .on && listen.isEnabled && volumeSlider.isEnabled && soundHint.isHidden)
        precondition(!volumeSlider.isHidden && !listen.isHidden && percent.stringValue=="60%")
        // Verify the control at the centre of each visible drawing in its window.
        func checkHit(_ view:NSView) {
            let point=surface.convert(pt(view.bounds.midX,view.bounds.midY),from:view)
            let hit=surface.hitTest(surface.convert(point,to:surface.superview))
            precondition(hit===view || hit?.isDescendant(of:view)==true)
        }
        for v in [wheel,soundSwitch,listen,volumeSlider,replay] as [NSView] {checkHit(v)}
        for b in modes {checkHit(b)}
        for button in [tapSwitch,liftSwitch] {checkHit(button);precondition(button.state == .on)}
        tapSwitch.performClick(nil)
        precondition(!owner.tapEnabled && owner.liftEnabled && owner.wheelEnabled)
        liftSwitch.performClick(nil)
        precondition(!owner.liftEnabled && !owner.prefs.bool(forKey:"liftEnabled"))
        for action in [PlayAction.stamp,.lift,.toss] {
            play.showFrame(action,time:action.keyTime)
            precondition(play.hint.stringValue.contains("关闭"))
        }
        tapSwitch.performClick(nil);liftSwitch.performClick(nil)
        precondition(owner.tapEnabled && owner.liftEnabled && owner.prefs.bool(forKey:"tapEnabled"))
        play.showFrame(.feed,time:PlayAction.feed.keyTime)
        print("Separate stamp and lift controls, persistence and disabled hints passed")
        checkHit(desktopButton);desktopButton.performClick(nil)
        checkHit(desktop.login)
        precondition(!desktop.isHidden && desktop.login.state == .off)
        desktop.login.performClick(nil)
        precondition(desktop.login.state == .on && owner.loginPreference.status == .enabled)
        desktop.login.performClick(nil)
        precondition(desktop.login.state == .off && owner.loginPreference.status == .notRegistered)
        for i in [0,2,1] {
            let option=desktop.choices[i]
            checkHit(option);option.performClick(nil)
            precondition(owner.fullScreenRule.rawValue==i && option.state == .on)
            precondition(owner.prefs.integer(forKey:"fullScreenRule")==i)
        }
        desktop.login.settle();tapSwitch.settle();liftSwitch.settle();soundSwitch.settle()
        precondition(desktop.login.progress==0 && tapSwitch.progress==1 && liftSwitch.progress==1)
        capture("desktop",.aqua)
        trayKey(53)
        precondition(desktop.isHidden && window?.isVisible==true)
        print("Desktop options, isolated login item on/off, Escape and hit test passed")
        precondition(owner.prefs.bool(forKey:"interactionSounds") && volumeSlider.integerValue==60)
        RunLoop.main.run(until:Date().addingTimeInterval(0.36))
        precondition(soundSwitch.progress==1 && wheel.progress==1)
        capture("sound",.aqua);capture("sound-dark",.darkAqua)
        pick(.console)
        capture("console-sound",.aqua);capture("console-sound-dark",.darkAqua)
        desktopButton.performClick(nil)
        capture("console-desktop",.aqua);capture("console-desktop-dark",.darkAqua)
        dismissDesktop()
        precondition(!interaction.isHidden && soundSwitch.state == .on && volumeSlider.integerValue==60)
        follow.replay(.regular,reduce:false)
        follow.advance(to:0.82)
        let priorClock=follow.pose.clock
        pick(.journal)
        precondition(follow.pose.clock>=priorClock && !interaction.isHidden)
        follow.stop()
        owner.sounds.validatePlayers()
        volumeSlider.doubleValue=0;changeVolume()
        precondition(!listen.isEnabled && !owner.sounds.audible)
        capture("zero",.aqua)
        volumeSlider.doubleValue=100;changeVolume()
        precondition(owner.prefs.double(forKey:"interactionVolume")==1 && percent.stringValue=="100%")
        capture("full",.darkAqua)
        volumeSlider.doubleValue=42
        precondition(volumeSlider.sendAction(volumeSlider.action,to:volumeSlider.target))
        precondition(owner.prefs.double(forKey:"interactionVolume")==0.42 && listen.isEnabled)
        listen.performClick(nil)
        owner.menu.performActionForItem(at:3)
        precondition(!owner.sounds.enabled && !volumeSlider.isEnabled && soundSwitch.state == .off)
        let restored=CatSounds(owner.prefs,check:true)
        precondition(!restored.enabled && restored.volume==0.42)
        print("Audio off by default, menu, switch, volume, zero, preview, persistence passed")
        tabs.preferences.performClick(nil)
        guard !preferences.isHidden,interaction.isHidden,!follow.playing else {exit(81)}
        heading.performClick(nil)
        guard !nameField.isHidden,heading.isHidden else {exit(15)}
        func input(_ draft:String) {
            if let editor=nameField.currentEditor() {editor.string=draft}
            nameField.stringValue=draft
            reflectName()
        }
        input("橘子")
        owner.openSettings()
        guard !nameField.isHidden,nameField.stringValue=="橘子" else {exit(86)}
        capture("rename",.aqua)
        pick(.console)
        precondition(!nameField.isHidden && nameField.stringValue=="橘子" && owner.petName==PetName.fallback)
        capture("console-rename",.aqua)
        pick(.journal)
        cancelName.performClick(nil)
        guard owner.petName==PetName.fallback else {exit(15)}
        heading.performClick(nil)
        input(String(repeating:"🐈‍⬛",count:PetName.limit+1))
        guard !acceptName.isEnabled else {exit(15)}
        saveName()
        guard !nameField.isHidden,owner.petName==PetName.fallback else {exit(15)}
        input(String(repeating:"🐈‍⬛",count:PetName.limit))
        guard acceptName.isEnabled else {exit(15)}
        acceptName.performClick(nil)
        guard owner.petName.count==PetName.limit else {exit(15)}
        capture("name-long",.aqua)
        heading.performClick(nil);input("  \n   ");acceptName.performClick(nil)
        guard owner.savedChoices(reload:true).name==PetName.fallback,
              owner.prefs.object(forKey:"petName")==nil else {exit(15)}
        heading.performClick(nil);input("  橘子 🍊  ");acceptName.performClick(nil)
        let nickname="橘子 🍊"
        guard heading.title==nickname,owner.savedChoices(reload:true).name==nickname,
              owner.menu.items.first?.title=="打开面板…",owner.toggle.title=="隐藏"+nickname,
              owner.status.button?.toolTip?.hasPrefix(nickname)==true else {exit(15)}
        owner.showHide()
        guard owner.toggle.title=="显示"+nickname else {exit(15)}
        owner.showHide()
        guard owner.toggle.title=="隐藏"+nickname else {exit(15)}
        print("Name tests passed: default, cancel, Unicode, length, blank reset, persistence and menu labels")
        for button in coats {
            checkHit(button)
            button.performClick(nil)
            guard owner.canvas.coat==Coat.allCases[button.tag],preview.coat==owner.canvas.coat,
                  coats.filter({$0.state == .on}).count==1,button.state == .on,
                  owner.prefs.string(forKey:"coat")==owner.canvas.coat.rawValue else {exit(11)}
        }
        checkCustomizedCoat(owner)
        capture("settings-calico",.darkAqua)
        precondition(timer==nil && previewTime==nil)
        exposePanel()
        snack.performClick(nil)
        precondition(timer != nil && previewTime==nil)
        for _ in 0..<48 {preview.tick(1/60)}
        guard preview.pose.life.eating else {exit(12)}
        capture("settings-snack",.aqua)
        let bite=preview.pose.clock
        pick(.console)
        precondition(preview.pose.life.eating && preview.pose.clock>=bite && preview.coat == .calico)
        capture("console-snack",.aqua)
        pick(.journal)
        for _ in 0..<174 {preview.tick(1/60)}
        guard !preview.pose.life.eating else {exit(12)}
        advancePortrait(lastFrame+0.04)
        precondition(timer==nil && previewTime==nil)
        for b in sizeControl.buttons+tabs.buttons {checkHit(b)}
        for i in [0,2] {
            sizeControl.buttons[i].performClick(nil)
            precondition(sizeControl.buttons[i].state == .on && sizeControl.buttons.filter({$0.state == .on}).count==1)
            guard owner.canvas.scale==owner.scales[i],owner.sizeIndex==i,preview.sizeIndex==i else {exit(12)}
            capture(i==0 ? "small":"large",.aqua)
            if i==2 {pick(.console);capture("console-large",.aqua);pick(.journal)}
        }
        // Exercise actual focused controls, not the model's selection setter.
        func pressArrow(_ code:UInt16,on button:PlayButton) {
            guard let w=window,let event=NSEvent.keyEvent(with:.keyDown,location:.zero,
                modifierFlags:[],timestamp:0,windowNumber:w.windowNumber,context:nil,
                characters:code==123 ? "\u{F702}":"\u{F703}",charactersIgnoringModifiers:"",
                isARepeat:false,keyCode:code) else {exit(91)}
            button.keyDown(with:event)
        }
        pressArrow(123,on:sizeControl.buttons[2])
        precondition(owner.sizeIndex==1 && sizeControl.buttons[1].state == .on)
        pressArrow(124,on:sizeControl.buttons[1])
        precondition(owner.sizeIndex==2 && sizeControl.buttons[2].state == .on)
        pressArrow(124,on:tabs.preferences)
        precondition(!interaction.isHidden && tabs.interaction.state == .on)
        print("Size, tab arrow actions, audio detail visibility and volume extremes passed")
        var samples=[F]()
        for b in modes {
            b.performClick(nil)
            guard b.state == .on,owner.canvas.motion.mode==FollowMode.allCases[b.tag],
                  follow.pose.mode == owner.canvas.motion.mode,follow.coat == .calico else {exit(12)}
            precondition(!follow.playing && follow.pose.clock==sampleClock)
            b.performClick(nil)
            precondition(!follow.playing && follow.pose.clock==sampleClock)
            samples.append(follow.pose.presented.x)
            capture("mode-"+String(b.tag),.aqua)
        }
        precondition(samples[0]>samples[1] && samples[1]>samples[2])
        print("No autoplay on tab, mode selection or reselection. Replay button and live tab reentry passed")
        print("Mode preview positions at 425 ms",samples)
        replay.performClick(nil)
        follow.advance(to:3)
        guard !follow.playing else {exit(82)}
        capture("follow-rest",.aqua)
        wheel.performClick(nil)
        guard !owner.wheelEnabled,wheel.state == .off else {exit(12)}
        // Wait for the 205 ms spring and the next screen refresh.
        let limit=Date().addingTimeInterval(0.6)
        while (wheel.progress != 0 || soundSwitch.progress != 0) && Date()<limit {
            RunLoop.main.run(until:Date().addingTimeInterval(0.016))
        }
        precondition(wheel.progress==0 && soundSwitch.progress==0)
        precondition(tabs.covers(tabs.interaction))
        print("Arrow, Return and Escape in palette, animated tab position and switch completion passed")
        capture("wheel-off",.aqua)
        let saved=owner.savedChoices(reload:true)
        guard saved.coat == .calico,saved.size==2,saved.mode == .slow,!saved.wheel else {exit(13)}
        owner.resize(1);owner.selectMode(.regular);owner.switchWheel()
        guard sizeControl.buttons[1].state == .on,modes[1].state == .on,wheel.state == .on else {exit(13)}
        owner.setCoat(.black);owner.rename("")
        print("Settings passed: six coats, live preview, snack, mode, scale, wheel, menu sync, preferences")
        // Keep snapshots on the approved native controls, with an isolated
        // defaults suite. No synthetic press is ever posted to the system.
        guard let w=window else {exit(60)}
        func shortcut(_ key:String) {
            guard let e=NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:.command,
                            timestamp:0,windowNumber:w.windowNumber,context:nil,characters:key,
                            charactersIgnoringModifiers:key,isARepeat:false,keyCode:key=="1" ? 18:key=="f" ? 3:19),
                  surface.performKeyEquivalent(with:e) else {exit(61)}
        }
        // A second launch while the panel is open must not change tabs.
        present()
        guard !interaction.isHidden,preferences.isHidden,play.isHidden else {exit(88)}
        w.performClose(nil)
        guard !w.isVisible,!follow.playing else {exit(89)}
        present()
        guard play.isHidden,!preferences.isHidden,w.contentView?.bounds.size==NSSize(width:548,height:458) else {exit(62)}
        exposePanel()
        RunLoop.main.run(until:Date().addingTimeInterval(0.18))
        shortcut("f")
        owner.openSettings()
        guard !interaction.isHidden,play.isHidden,preferences.isHidden,tabs.interaction.state == .on else {exit(83)}
        shortcut("2")
        guard !follow.playing,interaction.isHidden,!play.isHidden,preferences.isHidden,timer==nil,tabs.play.state == .on else {exit(63)}
        owner.openSettings()
        guard !play.isHidden,window===w else {exit(87)}
        print("Reopen preserves the nickname draft, follow tab, play tab and original window")
        capture("play",.aqua)
        pick(.console);capture("console-play",.aqua);capture("console-play-dark",.darkAqua)
        play.play(.toss,reduce:false)
        play.advance(0.84)
        let beforeChange=play.elapsed
        pick(.journal)
        precondition(!play.isHidden && play.active == .toss && play.elapsed>=beforeChange)
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {precondition(play.playing)}
        play.advance(0.065)
        precondition(play.elapsed>beforeChange)
        print("Theme changes preserved editor draft, feed, follow, toss, volume and selected tabs")
        checkHit(play.again)
        for b in play.cards {
            checkHit(b)
            b.performClick(nil)
            guard play.active.rawValue==b.tag,play.cards.filter({$0.state == .on}).count==1,b.state == .on else {exit(64)}
            play.advance(play.active.duration)
            guard !play.playing else {exit(65)}
            precondition(play.hint.stringValue==play.active.hint && !play.hint.frame.intersects(play.again.frame))
            precondition(play.hint.intrinsicContentSize.width<=play.hint.bounds.width)
            play.again.performClick(nil)
            guard play.active.rawValue==b.tag,play.elapsed<0.1 || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {exit(66)}
        }
        for (i,coat) in Coat.allCases.enumerated() {
            owner.setCoat(coat)
            guard play.coat==coat,play.cards.allSatisfy({$0.coat==coat}) else {exit(67)}
            let action=PlayAction.allCases[i%5]
            play.play(action,reduce:true)
            guard !play.playing,play.elapsed==action.keyTime else {exit(68)}
        }
        owner.rename(String(repeating:"🐈‍⬛",count:12))
        guard play.nickname==owner.petName else {exit(69)}
        play.play(.toss,reduce:true);capture("play-dark",.darkAqua)
        owner.switchWheel()
        play.play(.roll,reduce:true)
        guard play.hint.stringValue.contains("关闭") && play.again.title=="重播" && !owner.wheelEnabled else {exit(70)}
        capture("play-wheel-off",.aqua)
        owner.switchWheel()
        owner.setCoat(.black);owner.rename("")
        play.play(.toss,reduce:true);capture("play-flight",.aqua)
        play.play(.lift,reduce:true);capture("play-lift",.aqua)
        play.play(.roll,reduce:false)
        shortcut("1")
        guard play.isHidden,!play.playing,!preferences.isHidden else {exit(71)}
        tabs.play.performClick(nil)
        guard !play.isHidden else {exit(72)}
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            exposePanel()
            play.play(.feed)
            func checkPlayback(){
                let start=play.elapsed
                let deadline=Date().addingTimeInterval(0.55)
                while play.elapsed<start+0.08 && Date()<deadline {RunLoop.main.run(until:Date().addingTimeInterval(0.016))}
                guard play.playing,play.elapsed>=start+0.08 else {
                    print("Play clock stalled",play.playing,play.elapsed,"window visibility",w.isVisible,w.occlusionState.rawValue,"key",w.isKeyWindow,"hidden",play.isHidden)
                    exit(73)
                }
                print("Live feed playback",theme.rawValue,start,play.elapsed)
            }
            checkPlayback()
            for other:PanelTheme in [.console,.journal] {
                let time=play.elapsed
                pick(other)
                precondition(play.elapsed>=time && play.active == .feed)
                checkPlayback()
            }
        }
        owner.checkPreferencesInput(w)
        w.performClose(nil)
        guard !play.playing,!follow.playing,timer==nil,!w.isVisible,owner.canvas.coat == .black,
              owner.savedChoices(reload:true).name==PetName.fallback else {exit(74)}
        print("Panel control hit tests and animated switch endpoints passed")
        print("Playground passed: three native tabs, Cmd+1/F/2, five actions and replay, six coats, long nickname, reduced motion, disabled wheel, display link and cleanup")

    }
}
