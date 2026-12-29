# Mewtip 花色定制（测试版）

**独立测试版 0.2.0 · 功能开发暂停**　[返回 Mewtip](../../README.md) · [English](#english)

可以从一张照片开始，也可以自己选花色。这个独立窗口用来试配色和花纹。**「就用这只」只会把小猫放到本次会话的「我的猫」里。** 退出后设计会丢失，桌面上跟随光标的小猫也不会改变。

## 在 Mac 上试用

需要 Apple 芯片 Mac、macOS 14 或更新版本、Python 3.9 或更新版本，以及带 Swift 编译器的 Xcode 或 Command Line Tools。请使用含有本目录的仓库源码。0.19.3 的安装包和源码包都不含此功能。

在仓库根目录执行下列命令。构建产物仅做本地签名，与桌面应用分开。

```sh
python3 Beta/CoatStudio/build.py
open "build/Mewtip 花色定制（测试版）.app"
```

1. 选择或拖入一张光线均匀、脸和身体花纹都清楚的单猫照片，建议使用 JPG、PNG 或 HEIC，文件不超过 36 MB。也可以点「自己捏一只」从基础花色开始。
2. 看看第一只小猫像不像。大类认错了就点「换花色」。局部不对可以点「微调细节」，调整部位颜色、白胸、爪子和花斑。切换「站立」和「坐下」看看两种姿势。
3. 点「就用这只」回到面板。本次会话可以放一只定制猫，点「编辑」可以继续改。

## 已知限制

浅橘毛容易被认成白爪，白底小色块、长毛和复杂花斑也可能还原不准。多只猫、逆光、遮挡和过远的主体可能需要手选。结果是可编辑的近似图案。想留作参考，请在退出前截图。

[照片处理](Vision.swift)使用本机的 Apple Vision。照片不会由应用上传，试用不需要账号、API 密钥或另下识别模型。仓库不附带测试照片。界面通过 [WebKit](App.swift) 加载构建时打包的本地资源，自动识别需要运行 Mac 应用。

## English

**Standalone coat editor beta 0.2.0. Feature development is paused.** This separate Mac editor previews a coat from a photo or a preset. You can correct the suggested coat, edit markings and compare standing and sitting poses. The interface is in Chinese.

Use the commands above from a checkout containing this directory. You need an Apple silicon Mac with macOS 14 or later, Python 3.9+ and Xcode or Command Line Tools with Swift. The desktop app and its 0.19.3 downloads are unchanged.

Photos are processed on the Mac. Try a single well-lit cat with its face and coat visible. The result can miss patches or mistake light fur for white paws. The editor keeps one design for the current session. Quitting discards it. It does not update the cat that follows your cursor.

[GPL-3.0-only](../../LICENSE) · [Credits](../../NOTICE.md)
