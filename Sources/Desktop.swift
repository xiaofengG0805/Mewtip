// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit
import ServiceManagement

// Read the macOS setting every time this card is opened. Never register
// as a side effect of a launch or an upgrade.
final class LoginPreference {
    private var simulated:SMAppService.Status?
    init(isolated:Bool) {if isolated {simulated = .notRegistered}}
    var status:SMAppService.Status {simulated ?? SMAppService.mainApp.status}
    func toggle() throws {
        if simulated != nil {
            simulated = status == .enabled ? .notRegistered:.enabled
        } else {
            switch status {
            case .enabled:try SMAppService.mainApp.unregister()
            case .requiresApproval:SMAppService.openSystemSettingsLoginItems()
            default:try SMAppService.mainApp.register()
            }
        }
    }
    var hint:String {
        switch status {
        case .enabled:return "登录 Mac 后，自动回到桌面"
        case .requiresApproval:return "需要系统批准，点开关前往登录项"
        case .notFound:return "请从固定位置打开 App，再试一次"
        default:return "下次登录 Mac 时自动启动"
        }
    }
}


enum FullScreenRule:Int, CaseIterable {
    case off,media,all
    var label:String {["关闭","影音与演示","所有全屏"][rawValue]}
    var note:String {["全屏时继续陪伴","常见播放器和演示软件全屏时隐藏","包括浏览器和办公软件的全屏窗口"][rawValue]}
    private static let players:Set<String>=[
        "com.apple.QuickTimePlayerX","com.apple.TV","com.apple.iWork.Keynote",
        "com.microsoft.Powerpoint","org.videolan.vlc","com.colliderli.iina","io.mpv",
        "com.movist.Movist","com.movist.MovistPro","com.kmplayer.kmplayer"
    ]
    func considers(_ id:String)->Bool {
        self == .all || (self == .media && Self.players.contains(id))
    }
    func matches(_ id:String,options:NSApplication.PresentationOptions,
                 window:CGRect,display:CGRect)->Bool {
        guard considers(id),abs(window.minX-display.minX)<=2,abs(window.minY-display.minY)<=2,
              abs(window.maxX-display.maxX)<=2,abs(window.maxY-display.maxY)<=2 else {return false}
        // Some players create a borderless presentation window instead
        // of a full-screen Space. A maximised document keeps its menu bar.
        return options.contains(.fullScreen) || options.contains(.hideMenuBar) ||
               options.contains([.autoHideDock,.autoHideMenuBar]) || Self.players.contains(id)
    }
    func coversPointer(_ app:NSRunningApplication)->Bool {
        guard let id=app.bundleIdentifier,considers(id) else {return false}
        let mouse=NSEvent.mouseLocation, screens=NSScreen.screens
        guard let primary=screens.first,let current=screens.first(where:{$0.frame.contains(mouse)}) else {return false}
        let frame=current.frame
        let display=CGRect(x:frame.minX,y:primary.frame.maxY-frame.maxY,width:frame.width,height:frame.height)
        let options=NSApp.currentSystemPresentationOptions
        // Inspect only window geometry, owner and layer. No pixels, window
        // titles, accessibility control or screen capture are needed.
        guard let list=CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] else {return false}
        for item in list where item[kCGWindowOwnerPID as String] as? pid_t==app.processIdentifier {
            guard let layer=item[kCGWindowLayer as String] as? Int,layer>=0,layer<1000,
                  (item[kCGWindowAlpha as String] as? Double ?? 1)>0,
                  let box=item[kCGWindowBounds as String] as? NSDictionary,
                  let bounds=CGRect(dictionaryRepresentation:box) else {continue}
            if matches(id,options:options,window:bounds,display:display) {return true}
        }
        return false
    }
}

// User intent and temporary suppression are independent. Choosing "show"
// inside a presentation overrides suppression until the presentation ends.
struct DesktopVisibility {
    private(set) var hiddenByUser=false
    private var covered=false,override=false
    var hidden:Bool {hiddenByUser || (covered && !override)}
    mutating func toggle(){
        if hidden {hiddenByUser=false;override=covered}
        else {hiddenByUser=true;override=false}
    }
    mutating func cover(_ value:Bool) {
        if !value {override=false}
        covered=value
    }
}


// Keep the title bar and all controls reachable when the primary display,
// scale, work area or active output changes.
func fittedPanel(_ frame:CGRect,areas:[CGRect],mouse:CGPoint)->CGRect {
    if areas.contains(where:{$0.contains(frame)}) {return frame}
    func area(_ r:CGRect)->F {
        let clip=r.intersection(frame)
        return clip.isNull ? 0:clip.width*clip.height
    }
    guard let most=areas.max(by:{area($0)<area($1)}) else {return frame}
    let lost=area(most)==0
    let screen=lost ? (areas.first{$0.contains(mouse)} ?? areas[0]):most
    let x=lost ? screen.midX-frame.width/2:frame.minX
    let y=lost ? screen.midY-frame.height/2:frame.minY
    return CGRect(x:max(screen.minX,min(x,screen.maxX-frame.width)),
                  y:min(screen.maxY-frame.height,max(y,screen.minY)),width:frame.width,height:frame.height)
}
