// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit
import QuartzCore

final class CatView:NSView {
    var motion = Motion()
    var coat:Coat = .black
    var scale:F = 0.84
    var subPixel = CGPoint.zero
    var renders = 0
    override var isFlipped:Bool { true }
    override func draw(_ dirtyRect:NSRect) {
        guard let c=NSGraphicsContext.current?.cgContext else {return}
        c.clear(bounds)
        c.saveGState()
        c.translateBy(x:bounds.midX+subPixel.x,y:bounds.midY-subPixel.y)
        drawCat(c,motion,scale,coat:coat,desktopPixels:window?.backingScaleFactor ?? 0)
        c.restoreGState()
        renders += 1
    }
}

// Keep the original bundle identifier and preference keys for upgrades.
enum Brand {
    static let name = Bundle.main.object(forInfoDictionaryKey:"CFBundleDisplayName") as? String ?? "Mewtip"
}

enum PetName {
    static let fallback="小爪"
    static let limit=12
    static func normalized(_ name:String)->String {
        // A nickname must fit on a single line in the system menu.
        let trimmed=name.split(whereSeparator:{$0.isWhitespace}).joined(separator:" ")
        return trimmed.isEmpty ? fallback:trimmed
    }
}

final class Companion:NSObject,NSApplicationDelegate {
    var instance:SingleInstance?
    lazy var loginPreference=LoginPreference(isolated:check)
    private(set) var petName=PetName.fallback
    func rename(_ input:String) {
        let name=PetName.normalized(input)
        guard name.count<=PetName.limit else {return}
        petName=name
        if name==PetName.fallback {prefs.removeObject(forKey:"petName")}
        else {prefs.set(name,forKey:"petName")}
        refreshLabels()
        settings?.sync()
    }
    private func refreshLabels() {
        toggle.title=(link?.isPaused == true ? "显示":"隐藏")+petName
        let mode=canvas.motion.mode
        let help=wheelEnabled ? " · 上滚向左，下滚向右":""
        status.button?.toolTip=petName+" · "+mode.title+"（"+mode.hint+"）"+help+" · 中键喂小鱼干"
        status.button?.setAccessibilityLabel(Brand.name+"，"+petName)
    }
    let canvas=CatView(frame:NSRect(x:0,y:0,width:168,height:276))
    let menu=NSMenu()
    var panel:NSPanel!
    var status:NSStatusItem!
    var link:CADisplayLink!
    var sawFlight=false, sawRoll=false, sawReturn=false
    var started=0.0
    var lastTime=0.0, ticks=0, maxGap=0.0
    var intervals=[Double](), animationSteps=[Double](), tossSteps=[Double]()
    var lastPresentation=0.0
    private(set) var toggle:NSMenuItem!
    private(set) var sizeIndex=1
    let scales:[F]=[0.58,0.84,1.18]
    let checkAdoption=CommandLine.arguments.contains("--check-adoption")
    let check=CommandLine.arguments.contains("--check") || CommandLine.arguments.contains("--check-adoption")
    private var wakeMonitor:Any?
    private var quiet=false
    private var wakeButtons=0
    private func setQuiet(_ value:Bool) {
        guard value != quiet else {return}
        quiet=value
        // Sample at least 30 times per second even in deep sleep. Temporary
        // event observation wakes a resting overlay ahead of its next tick.
        link.preferredFrameRateRange=value ? CAFrameRateRange(minimum:30,maximum:30,preferred:30):.default
        if !value {
            if let wakeMonitor {NSEvent.removeMonitor(wakeMonitor);self.wakeMonitor=nil}
        } else if !check {
            wakeMonitor=NSEvent.addGlobalMonitorForEvents(matching:[.mouseMoved,.leftMouseDown,.rightMouseDown]) { [weak self] e in
                guard let self,self.quiet,self.panel.isVisible else {return}
                if e.type == .leftMouseDown {self.wakeButtons |= 1}
                if e.type == .rightMouseDown {self.wakeButtons |= 2}
                self.setQuiet(false)
            }
        }
    }
    private var middlePulse=false
    private var wheelPulse:F=0
    private var soundToggle:NSMenuItem!
    lazy var sounds=CatSounds(prefs,check:check)
    private(set) var wheelEnabled=true
    private(set) var tapEnabled=true,liftEnabled=true
    private var settings:CatSettings?
    private let testDomain="local.pointercat.check."+UUID().uuidString
    lazy var prefs:UserDefaults=check ? UserDefaults(suiteName:testDomain)! : .standard

    func savedChoices(reload:Bool=false)->(coat:Coat,mode:FollowMode,size:Int,wheel:Bool,name:String) {
        let prefs=check && reload ? UserDefaults(suiteName:testDomain)!:self.prefs
        let coat=Coat.saved(in:prefs)
        let mode=prefs.string(forKey:"followMode").flatMap(FollowMode.init(rawValue:)) ?? .regular
        let size=prefs.object(forKey:"sizeIndex") as? Int ?? 1
        let name=PetName.normalized(prefs.string(forKey:"petName") ?? "")
        return (coat,mode,scales.indices.contains(size) ? size:1,prefs.object(forKey:"wheelRoll") as? Bool ?? true,
                name.count<=PetName.limit ? name:PetName.fallback)
    }
    private func preferencesWindow()->CatSettings {
        if let settings {return settings}
        let controller=CatSettings(self)
        settings=controller
        return controller
    }
    private var adoption:Adoption?
    private var welcomeMenu=NSMenu()
    private var hint:NSPanel?
    var needsAdoption:Bool {
        // Older versions only persisted user changes. A previous selection or
        // a saved settings window is enough to recognise a returning user.
        let keys=["coat","petName","sizeIndex","followMode","wheelRoll","NSWindow Frame PointerCatPreferences"]
        return !prefs.bool(forKey:"adoptionComplete") && !keys.contains{prefs.object(forKey:$0) != nil}
    }
    @objc func openSettings() {
        if let adoption {adoption.present();return}
        preferencesWindow().present()
    }
    private func exerciseAdoption() {
        precondition(checkAdoption && needsAdoption)
        for key in ["coat","petName","sizeIndex","wheelRoll","followMode","NSWindow Frame PointerCatPreferences"] {
            prefs.set("legacy",forKey:key)
            precondition(!needsAdoption)
            prefs.removeObject(forKey:key)
        }
        precondition(needsAdoption)
        let args=CommandLine.arguments
        let folder=args.firstIndex(of:"--export-adoption").flatMap{i in args.indices.contains(i+1) ? args[i+1]:nil}
        beginAdoption(first:true)
        DispatchQueue.main.asyncAfter(deadline:.now()+1.65) { [self] in
            guard let card=adoption,link.isPaused,status.menu===welcomeMenu else {exit(40)}
            openSettings()
            guard adoption===card,settings==nil,link.isPaused else {exit(84)}
            print("Second launch reuses the adoption window without opening settings")
            card.checkDraft(export:folder,cancel:false)
            DispatchQueue.main.asyncAfter(deadline:.now()+0.46) { [self] in
                if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion && adoption?.inFlight != true {exit(41)}
                print("Takeoff OK (reduce motion:",NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,")")
            }
            DispatchQueue.main.asyncAfter(deadline:.now()+1.6) { [self] in
                let loaded=savedChoices(reload:true)
                guard adoption==nil,!link.isPaused,canvas.renders>0,panel.isVisible,status.menu===menu,
                      loaded.coat == .calico,loaded.name=="花卷",!needsAdoption else {exit(42)}
                selectMode(.slow);resize(0);switchWheel()
                for hidden in [false,true] {
                    if hidden {showHide()}
                    beginAdoption(first:false)
                    guard let draft=adoption else {exit(43)}
                    draft.checkDraft(export:nil,cancel:true)
                    let p=savedChoices(reload:true)
                    guard adoption==nil,link.isPaused==hidden,panel.isVisible != hidden,
                          p.coat == .calico,p.name=="花卷",p.size==0,p.mode == .slow,!p.wheel else {exit(44)}
                }
                print("Landing, saved name/coat, upgrade bypass, replay cancellation, hidden state and preserved preferences passed")
                quit()
            }
        }
    }
    private func beginAdoption(first:Bool) {
        guard adoption==nil else {adoption?.present();return}
        settings?.close()
        sounds.stop()
        let view=Adoption(self,first:first)
        adoption=view
        setQuiet(false);wakeButtons=0;link.isPaused=true;panel.orderOut(nil);middlePulse=false;wheelPulse=0
        hint?.orderOut(nil);hint=nil
        status.menu=welcomeMenu
        view.present()
    }
    func commitAdoption(_ coat:Coat,_ name:String) {
        setCoat(coat);rename(name)
        prefs.set(true,forKey:"adoptionComplete")
    }
    func endAdoption(_ view:Adoption,accepted:Bool,landing:Motion?) {
        guard adoption===view else {return}
        adoption=nil;status.menu=menu
        if view.first && !accepted {quit();return}
        if !accepted && view.wasHidden {refreshLabels();return}
        if let landing {
            canvas.motion=landing
        } else {
            let mode=canvas.motion.mode
            canvas.motion=Motion();canvas.motion.mode=mode
        }
        updateScreenFrames()
        lastTime=0;lastPresentation=0
        updateCat()
        panel.orderFrontRegardless();link.isPaused=false
        refreshLabels()
        if view.first && accepted && !check {observeDesktop();showHint()}
    }
    private func showHint() {
        guard let button=status.button,let bar=button.window,let screen=bar.screen else {return}
        let target=bar.convertPoint(toScreen:button.convert(pt(button.bounds.midX,0),to:nil))
        let x=max(screen.frame.minX+8,min(target.x-110,screen.frame.maxX-228))
        let rect=NSRect(x:x,y:bar.frame.minY-49,width:220,height:40)
        let tip=NSPanel(contentRect:rect,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        tip.backgroundColor = .clear;tip.isOpaque=false;tip.hasShadow=true
        tip.hidesOnDeactivate=false;tip.ignoresMouseEvents=true;tip.level = .statusBar
        let box=NSVisualEffectView(frame:NSRect(origin:.zero,size:rect.size))
        box.material = .popover;box.state = .active;box.wantsLayer=true
        box.layer?.cornerRadius=12;box.layer?.masksToBounds=true
        let label=NSTextField(labelWithString:"点菜单栏的爪印，就能找到我")
        label.sizeToFit();label.setFrameOrigin(pt((220-label.frame.width)/2,(40-label.frame.height)/2))
        box.addSubview(label);tip.contentView=box
        hint=tip;tip.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline:.now()+3.6){[weak self,weak tip] in
            guard let self,let tip,self.hint===tip else {return}
            tip.orderOut(nil);self.hint=nil
        }
    }

    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {
        if !check && link != nil {openSettings()}
        return false
    }
    lazy var myCat = CustomCoat.saved(in:prefs)
    func setCoat(_ coat:Coat) {
        if let design=coat.design {
            prefs.set(design.data,forKey:CustomCoat.key)
            myCat=design
        }
        canvas.coat=coat
        canvas.needsDisplay=true
        prefs.set(coat.rawValue,forKey:"coat")
        settings?.sync()
    }
    private var mouseMonitors=[Any]()
    private var localPress=0
    // A press that starts in Settings belongs to the native control until
    // release, even if a drag leaves that window. Never consume the event.
    private func trackLocal(_ e:NSEvent) {
        guard let eventWindow=e.window,
              eventWindow===settings?.window || eventWindow===settings?.studio?.window ||
              (eventWindow.sheetParent != nil && eventWindow.sheetParent===settings?.studio?.window)
        else {observe(e);return}
        switch e.type {
        case .leftMouseDown:localPress |= 1
        case .rightMouseDown:localPress |= 2
        case .otherMouseDown:if e.buttonNumber==2 {localPress |= 4}
        default:break
        }
    }

    // Preserve brief clicks and coalesce wheel samples per display frame.
    // Both local and global observers leave app scrolling and clicks intact.
    private func observeMouse() {
        let events:NSEvent.EventTypeMask=[.otherMouseDown,.scrollWheel]
        if let monitor=NSEvent.addGlobalMonitorForEvents(matching:events,handler:{[weak self] e in
            self?.observe(e)
        }) {mouseMonitors.append(monitor)}
        let local=events.union([.leftMouseDown,.rightMouseDown])
        if let monitor=NSEvent.addLocalMonitorForEvents(matching:local,handler:{[weak self] e in
            self?.trackLocal(e)
            return e
        }) {mouseMonitors.append(monitor)}
    }
    private func observe(_ event:NSEvent) {
        guard panel.isVisible else {return}
        setQuiet(false)
        if event.type == .otherMouseDown {
            if event.buttonNumber==2 {middlePulse=true}
            return
        }
        guard wheelEnabled, event.type == .scrollWheel, event.momentumPhase.isEmpty,
              event.modifierFlags.intersection([.command,.control,.option,.shift]).isEmpty else {return}
        let dy=event.scrollingDeltaY
        guard abs(dy)>abs(event.scrollingDeltaX), dy != 0 else {return}
        wheelPulse=event.isDirectionInvertedFromDevice ? -dy:dy
    }
    private func sampleButtons(_ pressed:Int)->Int {
        defer {middlePulse=false;wakeButtons=0}
        localPress &= pressed
        return ((pressed & 7) | wakeButtons | (middlePulse ? 4:0)) & ~localPress
    }
    func applicationWillTerminate(_ notification:Notification) {
        detectionTimer?.invalidate()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        if check {prefs.removePersistentDomain(forName:testDomain)}
        if let wakeMonitor {NSEvent.removeMonitor(wakeMonitor)}
        for monitor in mouseMonitors {NSEvent.removeMonitor(monitor)}
    }
    func item(_ title:String,_ action:Selector) -> NSMenuItem {
        let i=menu.addItem(withTitle:title,action:action,keyEquivalent:"")
        i.target=self
        return i
    }
    private func updateScreenFrames() {
        if !check {
            canvas.motion.configureDisplays(NSScreen.screens.map{$0.frame},mouse:NSEvent.mouseLocation,size:canvas.scale)
        }
    }
    func applicationDidChangeScreenParameters(_ notification:Notification) {
        guard !check,link != nil else {return}
        updateScreenFrames()
        settings?.recoverPosition()
        if let w=adoption?.window {
            w.setFrameOrigin(fittedPanel(w.frame,areas:NSScreen.screens.map{$0.visibleFrame},mouse:NSEvent.mouseLocation).origin)
        }
        guard adoption==nil else {return}
        updateEnvironment()
        if !link.isPaused {
            lastTime=0;lastPresentation=0;updateCat();canvas.needsDisplay=true
        }
    }
    func applicationDidFinishLaunching(_ notification:Notification) {
        updateScreenFrames()
        panel=NSPanel(contentRect:canvas.bounds,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        panel.backgroundColor = .clear
        panel.isOpaque=false;panel.hasShadow=false;panel.ignoresMouseEvents=true
        panel.hidesOnDeactivate=false;panel.animationBehavior = .none
        panel.level = .statusBar
        panel.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle,.stationary]
        panel.contentView=canvas
        status=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        status.button?.image=NSImage(systemSymbolName:"pawprint.fill",accessibilityDescription:Brand.name)
        if status.button?.image==nil {status.button?.title=Brand.name}
        let saved=savedChoices()
        canvas.coat=saved.coat
        petName=saved.name
        wheelEnabled=saved.wheel
        tapEnabled=prefs.object(forKey:"tapEnabled") as? Bool ?? true
        liftEnabled=prefs.object(forKey:"liftEnabled") as? Bool ?? true
        canvas.motion.mode=saved.mode
        sizeIndex=saved.size
        canvas.scale=scales[sizeIndex]

        let preferences=item("打开面板…",#selector(openSettings))
        preferences.keyEquivalent=","
        menu.addItem(.separator())
        toggle=item("隐藏"+petName,#selector(showHide))
        soundToggle=item("互动音效",#selector(switchSounds))
        soundToggle.state=sounds.enabled ? .on:.off
        soundToggle.toolTip="在面板里调整音量、试听猫叫"
        menu.addItem(.separator())
        _=item("退出 "+Brand.name,#selector(quit))
        status.menu=menu
        refreshLabels()
        for (title,action) in [("继续领养…",#selector(openSettings)),("退出 "+Brand.name,#selector(quit))] {
            let entry=welcomeMenu.addItem(withTitle:title,action:action,keyEquivalent:"")
            entry.target=self
        }
        link=panel.displayLink(target:self,selector:#selector(frame))
        link.isPaused=true;link.add(to:.main,forMode:.common)
        observeMouse()
        started=CACurrentMediaTime()
        // Register after choosing the adoption or desktop state. Launch
        // requests received while loading are replayed on the main queue.
        defer {instance?.listen { [weak self] in self?.openSettings() }}
        if checkAdoption {exerciseAdoption();return}
        if !check && needsAdoption {beginAdoption(first:true);return}
        if check {
            updateCat();panel.orderFrontRegardless();link.isPaused=false
        }
        observeDesktop()
        if check {print("Middle-button and wheel monitors installed",mouseMonitors.count)}
        if check {
            DispatchQueue.main.asyncAfter(deadline:.now()+3.4) { [self] in
                print("Callbacks: \(ticks), drawn: \(canvas.renders), max interval: \(maxGap) s, display maximum: \(panel.screen?.maximumFramesPerSecond ?? 0)")
                if !intervals.isEmpty {
                    let times=intervals.sorted()
                    print("Median and p95 callback interval (ms):",times[times.count/2]*1000,times[Int(Double(times.count)*0.95)]*1000)
                }
                if !animationSteps.isEmpty {
                    let steps=animationSteps.sorted()
                    let p95=Int(Double(steps.count)*0.95)
                    print("Raw display median / p95 / max (ms):",steps[steps.count/2]*1000,steps[p95]*1000,steps.last!*1000)
                }
                if !tossSteps.isEmpty {
                    let steps=tossSteps.sorted()
                    print("Simulated airborne and roll median / p95 / max (ms):",steps[steps.count/2]*1000,steps[steps.count*95/100]*1000,steps.last!*1000)
                }
                guard ticks>5 && canvas.renders>2 && panel.isVisible && panel.ignoresMouseEvents && !panel.isKeyWindow else {exit(2)}
                // Exercise a very short click without posting a system event.
                guard let cg=CGEvent(mouseEventSource:nil,mouseType:.otherMouseDown,
                                     mouseCursorPosition:.zero,mouseButton:.center),
                      let e=NSEvent(cgEvent:cg) else {exit(9)}
                observe(e)
                guard sampleButtons(0)==4 && sampleButtons(0)==0 &&
                    sampleButtons(8)==0 && sampleButtons(7)==7 else {exit(9)}
                print("Middle-button pulse and button masks passed")
                func testWheel(_ y:Int32,_ x:Int32)->F {
                    guard let cg=CGEvent(scrollWheelEvent2Source:nil,units:.line,wheelCount:2,
                                         wheel1:y,wheel2:x,wheel3:0) else {exit(10)}
                    cg.flags=[]
                    guard let event=NSEvent(cgEvent:cg) else {exit(10)}
                    wheelPulse=0;observe(event)
                    return wheelPulse
                }
                guard mouseMonitors.count==2, testWheel(2,0)>0, testWheel(-2,0)<0,
                      testWheel(0,3)==0, !middlePulse else {exit(10)}
                switchWheel()
                guard testWheel(2,0)==0 && !wheelEnabled else {exit(10)}
                switchWheel()
                print("Vertical wheel, horizontal filter and toggle passed")
                let rows=menu.items
                guard canvas.motion.mode == .regular, rows.count==6, rows[1].isSeparatorItem, rows[4].isSeparatorItem,
                      rows[0].title=="打开面板…", rows[0].action == #selector(openSettings),
                      rows[0].keyEquivalent==",", rows[0].keyEquivalentModifierMask == .command,
                      rows[2]===toggle, toggle.title=="隐藏"+petName, rows[3]===soundToggle,
                      soundToggle.title=="互动音效", rows[5].title=="退出 "+Brand.name,
                      rows[5].action == #selector(quit) else {exit(5)}
                menu.performActionForItem(at:2)
                guard !panel.isVisible,toggle.title=="显示"+petName else {exit(6)}
                menu.performActionForItem(at:2)
                guard panel.isVisible,toggle.title=="隐藏"+petName else {exit(6)}
                menu.performActionForItem(at:3)
                guard sounds.enabled,soundToggle.state == .on else {exit(7)}
                menu.performActionForItem(at:3)
                print("Four menu commands, separators, Cmd+comma, nickname, visibility and sound checkmark passed")
                let paths=CommandLine.arguments
                let dir=paths.firstIndex(of:"--export-settings").flatMap{i in paths.indices.contains(i+1) ? paths[i+1]:nil}
                precondition(!sounds.enabled && soundToggle.state == .off)
                preferencesWindow().checkControls(self,export:dir)
                precondition(!sounds.enabled && soundToggle.state == .off)
                selectMode(.slow);resize(2);showHide()
                guard !panel.isVisible && canvas.motion.mode == .slow && canvas.scale==scales[2] else {exit(3)}
                openSettings()
                guard !panel.isVisible,link.isPaused,settings?.window?.isVisible==true else {exit(85)}
                settings?.close()
                print("Reopening the panel preserves hidden state")
                showHide()
                guard panel.isVisible else {exit(4)}
                guard sawFlight && sawRoll && sawReturn else {exit(8)}
                checkCoverage()
                print("Overlay, flight, tumble, return, hide, show, size and follow mode checks passed")
                quit()
            }
        }
    }
    private var visibility=DesktopVisibility()
    private(set) var fullScreenRule=FullScreenRule.media
    private var detectionTimer:Timer?
    private func observeDesktop() {
        fullScreenRule=(prefs.object(forKey:"fullScreenRule") as? Int).flatMap(FullScreenRule.init) ?? .media
        guard !check else {return}
        for name in [NSWorkspace.didActivateApplicationNotification,NSWorkspace.activeSpaceDidChangeNotification,
                     NSWorkspace.didWakeNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self,selector:#selector(updateEnvironment),name:name,object:nil)
        }
        updateEnvironment()
    }
    func setFullScreenRule(_ rule:FullScreenRule) {
        fullScreenRule=rule;prefs.set(rule.rawValue,forKey:"fullScreenRule")
        visibility.cover(false)
        updateEnvironment()
    }
    @objc private func updateEnvironment() {
        guard adoption==nil,link != nil else {return}
        let front=check ? nil:NSWorkspace.shared.frontmostApplication
        let watch=front.map{$0.processIdentifier != getpid() && fullScreenRule.considers($0.bundleIdentifier ?? "")} ?? false
        // Re-check borderless playback and pointer display changes only
        // while an eligible app is frontmost. Manual hiding needs no timer.
        if watch && !visibility.hiddenByUser {
            if detectionTimer==nil {
                let timer=Timer(timeInterval:0.65,repeats:true){[weak self] _ in self?.updateEnvironment()}
                timer.tolerance=0.10
                RunLoop.main.add(timer,forMode:.common);detectionTimer=timer
            }
        } else {detectionTimer?.invalidate();detectionTimer=nil}
        let covered=watch && !visibility.hiddenByUser && front.map{fullScreenRule.coversPointer($0)}==true
        applyCoverage(covered)
    }
    private func applyCoverage(_ value:Bool) {
        visibility.cover(value)
        syncVisibility()
    }
    @objc func showHide() {
        if visibility.hiddenByUser && !check,let front=NSWorkspace.shared.frontmostApplication {
            visibility.cover(fullScreenRule.coversPointer(front))
        }
        visibility.toggle()
        syncVisibility()
        if !check {updateEnvironment()}
    }
    private func syncVisibility(){
        guard adoption==nil,link.isPaused != visibility.hidden else {return}
        if visibility.hidden {
            sounds.stop()
            middlePulse=false;wheelPulse=0;wakeButtons=0;localPress=0
            setQuiet(false);link.isPaused=true;panel.orderOut(nil)
        } else {
            let mode=canvas.motion.mode
            canvas.motion=Motion();canvas.motion.mode=mode;updateScreenFrames()
            lastTime=0;lastPresentation=0
            updateCat();panel.orderFrontRegardless();link.isPaused=false
        }
        refreshLabels()
    }
    private func checkCoverage(){
        precondition(check && panel.isVisible)
        applyCoverage(true)
        precondition(!panel.isVisible && link.isPaused)
        showHide()
        precondition(panel.isVisible)
        applyCoverage(true);precondition(panel.isVisible)
        applyCoverage(false)
        showHide();applyCoverage(true);applyCoverage(false)
        precondition(!panel.isVisible && link.isPaused)
        showHide()
        applyCoverage(true);applyCoverage(false)
        precondition(panel.isVisible && !link.isPaused)
        print("Automatic suppression, manual hide, explicit show and restore passed")
        // Validate real AppKit window placement and backing scale without
        // changing the desktop layout, moving the pointer or posting input.
        let original=panel.frame.origin
        for (i,screen) in NSScreen.screens.enumerated() {
            let origin=pt(screen.frame.midX-panel.frame.width/2,screen.frame.midY-panel.frame.height/2)
            panel.setFrameOrigin(origin)
            canvas.needsDisplay=true;panel.displayIfNeeded()
            precondition(screen.frame.contains(panel.frame) && panel.screen==screen)
            print("Overlay on physical display",i,"frame",screen.frame,"backing scale",panel.backingScaleFactor,
                  "maximum Hz",screen.maximumFramesPerSecond)
        }
        panel.setFrameOrigin(original)
        setQuiet(true)
        checkWakeButton()
        precondition(!quiet && !link.isPaused)
    }
    private func checkWakeButton(){
        guard check else {return}
        precondition(quiet)
        wakeButtons=1
        setQuiet(false)
        precondition(sampleButtons(0)==1 && sampleButtons(0)==0)
        print("Wake button consumed once on first active frame")
    }

    @objc func switchSounds() {
        sounds.setEnabled(!sounds.enabled)
        soundToggle.state=sounds.enabled ? .on:.off
        settings?.sync()
    }
    func switchTap() {
        tapEnabled.toggle();prefs.set(tapEnabled,forKey:"tapEnabled")
        settings?.sync()
    }
    func switchLift() {
        liftEnabled.toggle();prefs.set(liftEnabled,forKey:"liftEnabled")
        settings?.sync()
    }
    func switchWheel() {
        wheelEnabled.toggle();wheelPulse=0
        prefs.set(wheelEnabled,forKey:"wheelRoll")
        refreshLabels()
        settings?.sync()
    }
    func selectMode(_ mode:FollowMode) {
        canvas.motion.mode=mode
        prefs.set(mode.rawValue,forKey:"followMode")
        refreshLabels()
        settings?.sync()
    }
    func resize(_ index:Int) {
        guard scales.indices.contains(index) else {return}
        sizeIndex=index
        canvas.scale=scales[index]
        prefs.set(index,forKey:"sizeIndex")
        settings?.sync()
        canvas.needsDisplay=true
    }
    @objc func quit() {link.invalidate();NSApp.terminate(nil)}
    @objc func frame() { if adoption==nil {updateCat(presentation:link.targetTimestamp)} }
    func checkPreferencesInput(_ window:NSWindow) {
        precondition(check)
        for (type,mask) in [(NSEvent.EventType.leftMouseDown,1),(.rightMouseDown,2)] {
            guard let event=NSEvent.mouseEvent(with:type,location:pt(120,80),modifierFlags:[],timestamp:0,
                    windowNumber:window.windowNumber,context:nil,eventNumber:1,clickCount:1,pressure:1) else {exit(75)}
            trackLocal(event)
            guard sampleButtons(mask)==0,sampleButtons(0)==0,sampleButtons(mask)==mask else {exit(76)}
        }
        guard localPress==0,sampleButtons(0)==0 else {exit(77)}
        print("Settings press and drag isolation passed, next external click preserved")
    }
    private func pointerOverPreferences(_ point:CGPoint)->Bool {
        if let studio=settings?.studio?.window,studio.isVisible,!studio.isMiniaturized {
            if studio.isKeyWindow && studio.frame.contains(point) {return true}
            if let sheet=studio.attachedSheet,sheet.frame.contains(point) {return true}
        }
        guard let w=settings?.window,w.isVisible,w.isKeyWindow,!w.isMiniaturized else {return false}
        return w.frame.contains(point)
    }
    func updateCat(presentation:Double=0) {
        let now=CACurrentMediaTime()
        let elapsed = lastTime==0 ? 1/60.0 : now-lastTime
        // Advance to the display deadline, independent of when the main queue woke up.
        // Preserve skipped frames and refresh-rate changes. Discard stale timestamps.
        let scheduled=presentation-lastPresentation
        let valid=lastPresentation>0 && scheduled>0.001 && abs(scheduled-elapsed)<0.05
        let dt=valid ? scheduled:elapsed
        if check {ticks+=1}
        var mouse=NSEvent.mouseLocation
        guard let screen=NSScreen.screens.first(where:{$0.frame.contains(mouse)}) ?? NSScreen.main else {return}
        if check && !checkAdoption {
            let t=now-started
            let x=55*ease((t-0.05)/0.27)+1750*max(0,min(0.13,t-0.47))
            mouse=pt(screen.frame.midX+x-365,screen.frame.midY)
        }
        // A gesture already owned by the desktop must not synthesize a
        // release, hide the meal or mute its sound while crossing Settings.
        let inside=pointerOverPreferences(mouse) && !canvas.motion.feeding && !canvas.motion.carry.active
        let sampled=check && !checkAdoption ? (now-started<0.60 ? 1:0) : sampleButtons(NSEvent.pressedMouseButtons)
        // Coalesce only identical quiet frames, even if the display does
        // not honour a requested lower refresh rate.
        if presentation>0 && lastPresentation>0 && !inside && panel.alphaValue==1 &&
           canvas.motion.canWait(dt:dt,mouse:mouse,buttons:sampled,wheel:wheelPulse) {return}
        lastTime=now;lastPresentation=presentation
        if check && ticks>1 {
            maxGap=max(elapsed,maxGap);intervals.append(elapsed)
            animationSteps.append(dt)
        }
        let buttons=inside ? 0:sampled
        let wheel=check || inside ? 0:wheelPulse
        wheelPulse=0
        // Keep the overlay out of the preview and its controls, without
        // changing the user's visibility preference or pausing follow.
        let opacity:F=inside ? 0:1
        if panel.alphaValue != opacity {
            if inside {sounds.stop()}
            panel.alphaValue=opacity
        }
        if inside {canvas.motion.buttons=0}
        let soundFrame = !inside && sounds.audible ? SoundFrame(canvas.motion) : nil
        canvas.motion.pointer(to:mouse,dt:dt,size:canvas.scale,bounds:screen.frame,buttons:buttons,wheel:wheel,
                              tapEnabled:tapEnabled,liftEnabled:liftEnabled)
        setQuiet(canvas.motion.quietRate>0 && sampled==0 && !inside)
        if let soundFrame {sounds.advance(from:soundFrame,to:canvas.motion)}
        if check {
            let r=canvas.motion.release
            if r.active && r.thrown && !r.returning {tossSteps.append(canvas.motion.playbackStep)}
            sawFlight = sawFlight || r.height>10
            sawRoll = sawRoll || r.roll>0.3
            sawReturn = sawReturn || (r.returning && canvas.motion.runBlend>0.5)
        }
        if inside {return}
        let pos=canvas.motion.presented
        let origin=pt(pos.x.rounded()-canvas.bounds.midX,pos.y.rounded()-canvas.bounds.midY)
        canvas.subPixel=pt(pos.x-pos.x.rounded(),pos.y-pos.y.rounded())
        if panel.frame.origin != origin {panel.setFrameOrigin(origin)}
        canvas.needsDisplay=true
    }
}
if CommandLine.arguments.contains("--review") {review(CommandLine.arguments.last!)} else if CommandLine.arguments.contains("--film") { film() } else if CommandLine.arguments.contains("--preview") {
    cadenceTest()
    interactionChecks()
    locomotionChecks()
    preview(CommandLine.arguments.last!)
} else {
    // Self-checks use isolated preferences and never take the user's lock.
    let testing=CommandLine.arguments.contains("--check") || CommandLine.arguments.contains("--check-adoption")
    do {
        let instance=testing ? nil:try SingleInstance.acquire()
        if !testing && instance==nil {exit(0)}
        let app=NSApplication.shared
        let delegate=Companion()
        delegate.instance=instance
        app.setActivationPolicy(.accessory)
        app.delegate=delegate
        withExtendedLifetime(delegate) {app.run()}
    } catch {
        // Do not start a second overlay if the owner cannot be determined.
        NSLog("Mewtip startup failed: %@",error.localizedDescription)
        let alert=NSAlert()
        alert.messageText="无法启动 Mewtip"
        alert.informativeText="请检查当前用户的应用支持目录是否可写，然后重新打开。\n"+error.localizedDescription
        alert.runModal()
        exit(1)
    }
}
