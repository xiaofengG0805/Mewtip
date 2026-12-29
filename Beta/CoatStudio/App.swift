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

// Keep the WebKit handlers independent of the window's lifetime. Closing
// the editor drops its private data store, including the reference image.
private final class StudioChannel: NSObject, WKScriptMessageHandlerWithReply {
    weak var studio: CoatStudio?
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        guard let studio, let owner = studio.companion, message.frameInfo.isMainFrame,
              message.webView === studio.view, let action = message.body as? [String: String] else {
            replyHandler(nil, "Invalid request"); return
        }
        switch action["action"] {
        case "load":
            replyHandler(owner.myCat.map { String(decoding: $0.data, as: UTF8.self) } ?? "", nil)
            return
        case "apply":
            guard let json = action["skin"], json.utf8.count <= 16384,
                  let design = CustomCoat(data: Data(json.utf8)) else {
                replyHandler(nil, "Invalid coat"); return
            }
            owner.setCoat(.custom(design))
        case "close": break
        default: replyHandler(nil, "Unknown action"); return
        }
        replyHandler(true, nil)
        DispatchQueue.main.async { [weak studio] in studio?.close() }
    }
}

final class CoatStudio: NSWindowController, WKUIDelegate, WKNavigationDelegate, NSWindowDelegate {
    fileprivate weak var companion: Companion?
    private let page: URL
    let view: WKWebView
    var onClose: (() -> Void)?

    init?(_ app: Companion, parent: NSWindow) {
        guard let url = Bundle.main.url(forResource: "Studio", withExtension: "html") else { return nil }
        page = url
        companion = app
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let bridge = StudioChannel()
        config.userContentController.addScriptMessageHandler(VisionChannel(),contentWorld:.page,name:"mewtipVision")
        config.userContentController.addScriptMessageHandler(bridge,contentWorld:.page,name:"mewtipStudio")
        let area = parent.screen?.visibleFrame ?? parent.frame
        let w = min(1032,max(721,area.width-32)), h = min(622,max(525,area.height-62))
        let frame = NSRect(x:0,y:0,width:w,height:h)
        view = WKWebView(frame:frame,configuration:config)
        let panel = NSWindow(contentRect:frame,styleMask:[.titled,.closable,.resizable,.miniaturizable],
                             backing:.buffered,defer:false)
        super.init(window:panel)
        bridge.studio = self
        view.uiDelegate=self;view.navigationDelegate=self
        view.allowsBackForwardNavigationGestures=true
        panel.title="Mewtip · 花色定制（测试版）"
        panel.contentMinSize=NSSize(width:721,height:525)
        panel.contentView=view;panel.delegate=self;panel.isReleasedWhenClosed=false
        panel.collectionBehavior=[.moveToActiveSpace,.fullScreenAuxiliary]
        let centered = NSRect(x:area.midX-w/2,y:area.midY-panel.frame.height/2,width:w,height:panel.frame.height)
        panel.setFrame(panel.constrainFrameRect(centered,to:parent.screen),display:false)
        view.loadFileURL(page,allowingReadAccessTo:page)
    }
    required init?(coder:NSCoder) { fatalError() }
    func present() {
        if window?.isMiniaturized == true { window?.deminiaturize(nil) }
        window?.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ notification:Notification) {
        view.stopLoading()
        view.configuration.userContentController.removeAllScriptMessageHandlers()
        view.uiDelegate=nil;view.navigationDelegate=nil
        onClose?()
        onClose=nil
    }
    func webView(_ webView:WKWebView,decidePolicyFor action:WKNavigationAction,decisionHandler:@escaping(WKNavigationActionPolicy)->Void){
        guard let url=action.request.url,url.isFileURL,url.standardizedFileURL.path==page.standardizedFileURL.path else{decisionHandler(.cancel);return}
        decisionHandler(.allow)
    }
    func webView(_ webView:WKWebView,runOpenPanelWith parameters:WKOpenPanelParameters,initiatedByFrame frame:WKFrameInfo,completionHandler:@escaping([URL]?)->Void) {
        guard frame.isMainFrame,let window else{completionHandler(nil);return}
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
