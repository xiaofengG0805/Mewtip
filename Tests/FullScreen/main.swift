// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit
let left=CGRect(x:0,y:0,width:1728,height:1117),right=CGRect(x:1728,y:0,width:1600,height:900)
let apps=["com.apple.QuickTimePlayerX","org.videolan.vlc","com.apple.iWork.Keynote","com.microsoft.Powerpoint","com.colliderli.iina","com.apple.Safari","com.apple.TextEdit","com.microsoft.Word"]
var count=0
for rule in FullScreenRule.allCases {
    for (i,app) in apps.enumerated() {
        for shape in [left,right,left.insetBy(dx:0,dy:22),left.insetBy(dx:15,dy:12)] {
            for options:NSApplication.PresentationOptions in [[],.fullScreen,[.hideDock,.hideMenuBar]] {
                let expected=(rule == .all && (i<5 || !options.isEmpty) || rule == .media && i<5) && shape==left
                precondition(rule.matches(app,options:options,window:shape,display:left)==expected)
                count+=1
            }
        }
    }
}
var m=DesktopVisibility()
precondition(!m.hidden)
m.cover(true);precondition(m.hidden)
m.toggle();m.cover(true);precondition(!m.hidden)
m.cover(false);m.cover(true);precondition(m.hidden)
m.cover(false);m.toggle();m.cover(true);m.cover(false);precondition(m.hidden)
m.toggle();precondition(!m.hidden)
print("Fullscreen policy tests",count,"passed. User hide, override, restore passed.")
