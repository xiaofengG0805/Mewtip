// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit
import WebKit
import UniformTypeIdentifiers

// 主页面来自应用内资源。分析只接受本页发送的图片字节，不提供任意路径访问或网络请求。
final class VisionChannel: NSObject, WKScriptMessageHandlerWithReply {
    private let queue=DispatchQueue(label:"local.mewtip.photo.decode",qos:.userInitiated)
    func userContentController(_ userContentController:WKUserContentController,didReceive message:WKScriptMessage,
                               replyHandler:@escaping(Any?,String?)->Void) {
        guard message.frameInfo.isMainFrame,let raw=message.body as? String, raw.utf8.count <= 50_331_648 else{
            replyHandler(nil,"Invalid input");return
        }
        queue.async {
            autoreleasepool {
                guard let bytes=Data(base64Encoded:raw),let result=try? PetScan.scan(bytes),result["src"] != nil else{
                    DispatchQueue.main.async{replyHandler(nil,"Unreadable photo")};return
                }
                DispatchQueue.main.async{replyHandler(result,nil)}
            }
        }
    }
}

@main final class PhotoApp:NSObject, NSApplicationDelegate, WKUIDelegate, WKNavigationDelegate, NSWindowDelegate {
    private var window:NSWindow!
    private var view:WKWebView!
    private let channel=VisionChannel()
    private let page=Bundle.main.url(forResource:"Studio",withExtension:"html")!
    static func main(){
        let app=NSApplication.shared, delegate=PhotoApp()
        app.setActivationPolicy(.regular)
        app.delegate=delegate
        withExtendedLifetime(delegate){app.run()}
    }
    func applicationDidFinishLaunching(_ notification:Notification){
        let menu=NSMenu(),appItem=NSMenuItem(),sub=NSMenu()
        menu.addItem(appItem);appItem.submenu=sub
        sub.addItem(withTitle:"关闭窗口",action:#selector(NSWindow.performClose(_:)),keyEquivalent:"w")
        sub.addItem(withTitle:"退出花色定制测试版",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        NSApp.mainMenu=menu
        let cfg=WKWebViewConfiguration()
        cfg.websiteDataStore=WKWebsiteDataStore.nonPersistent()
        cfg.userContentController.addScriptMessageHandler(channel,contentWorld:.page,name:"mewtipVision")
        let frame=NSRect(x:0,y:0,width:1032,height:622)
        view=WKWebView(frame:frame,configuration:cfg)
        view.uiDelegate=self;view.navigationDelegate=self
        view.allowsBackForwardNavigationGestures=true
        window=NSWindow(contentRect:frame,styleMask:[.titled,.closable,.resizable,.miniaturizable],backing:.buffered,defer:false)
        window.title="Mewtip · 花色定制（测试版）"
        window.contentMinSize=NSSize(width:721,height:525)
        window.contentView=view;window.delegate=self;window.isReleasedWhenClosed=false
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
        view.loadFileURL(page,allowingReadAccessTo:page)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool{true}
    func webView(_ webView:WKWebView,decidePolicyFor action:WKNavigationAction,decisionHandler:@escaping(WKNavigationActionPolicy)->Void){
        guard let url=action.request.url,url.isFileURL,url.standardizedFileURL.path==page.standardizedFileURL.path else{decisionHandler(.cancel);return}
        decisionHandler(.allow)
    }
    func webView(_ webView:WKWebView,runOpenPanelWith parameters:WKOpenPanelParameters,initiatedByFrame frame:WKFrameInfo,completionHandler:@escaping([URL]?)->Void) {
        guard frame.isMainFrame else{completionHandler(nil);return}
        let picker=NSOpenPanel()
        picker.allowedContentTypes=[.image]
        picker.canChooseDirectories=false;picker.allowsMultipleSelection=false
        picker.prompt="选择照片"
        picker.beginSheetModal(for:window){response in completionHandler(response == .OK ? picker.urls:nil)}
    }
    func webViewWebContentProcessDidTerminate(_ webView:WKWebView){
        webView.loadFileURL(page,allowingReadAccessTo:page)
    }
}
