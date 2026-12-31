<p align="center"><img src="media/paw.png" width="78" alt="Mewtip"></p>
<h1 align="center">Mewtip</h1>
<p align="center">一只跟着光标跑的 Mac 桌面小猫<br><em>A little cat that follows your Mac cursor.</em></p>
<p align="center"><a href="https://github.com/xiaofengG0805/Mewtip/releases/download/v0.19.4-39/Mewtip-0.19.4-39-macOS-universal.zip"><strong>下载 Mac 通用版 0.19.4（39）</strong></a> · <a href="INSTALL.md">图文安装与设置</a> · <a href="BUILDING.md">源码与构建</a> · <a href="media/mewtip.mp4">12 秒演示 · MP4</a> · <a href="#english">English</a></p>

<p align="center"><a href="media/mewtip.mp4"><img src="media/mewtip.gif" width="900" alt="Mewtip 追随光标、跺脚、被拎起、打滚和吃小鱼干 · 12 秒循环演示"></a></p>

挪动鼠标，小猫会转头看向你要去的地方，再小跑着追上来。停下来歇口气，它可能正在舔爪子，也可能已经睡着了。

灵感来自 Bitan Paul 的《Cat Cursor》，小猫的原型是我家的黑猫。

## 安装

**Apple 芯片与 Intel Mac · macOS 14 或更高版本 · 中文界面**

同一个安装包适用于两种芯片。Intel 版本已通过 Rosetta 自检，尚未在 Intel 真机上验证。

1. [下载 Mewtip 0.19.4（39）](https://github.com/xiaofengG0805/Mewtip/releases/download/v0.19.4-39/Mewtip-0.19.4-39-macOS-universal.zip)，解压后把 `Mewtip.app` 拖进「应用程序」。升级时先退出旧版，再替换应用。[发行页](https://github.com/xiaofengG0805/Mewtip/releases/tag/v0.19.4-39)提供更新说明和 SHA-256 校验值。
2. 从「应用程序」打开 Mewtip，选花色、起名字，点「领养它」。默认设置就能用。
3. 点屏幕顶部的爪印 →「打开面板…」。Mewtip 常驻菜单栏，Dock 里没有图标。再次打开应用也能回到面板。

> **首次打开被拦截？** 这是本地签名的试用版，尚未经过 Apple 公证，也未在其他 Mac 上验证。
>
> 如果只提示无法验证开发者或无法检查应用，先[核对来源和安装包](INSTALL.md#首次打开被拦截)，确认可信后再按图操作。若提示已损坏、将损坏电脑或检测到恶意软件，请停止安装，参阅 [Apple 的说明](https://support.apple.com/zh-cn/102445)。

<p align="center"><a href="INSTALL.md#首次打开被拦截"><img src="media/guide/security.png" width="660" alt="系统设置路径示意。仅在开发者无法验证或应用无法检查、确认来源可信且文件一致时，查看隐私与安全性中 Mewtip 的仍要打开选项"></a></p>

**[查看完整图文指南](INSTALL.md)** · [领养小猫](INSTALL.md#领养小猫) · [找到菜单栏爪印](INSTALL.md#找到控制面板) · [音效、登录与全屏](INSTALL.md#常用设置)

## 给小猫换个样子

**[花色定制（测试版）](Beta/CoatStudio/)** 已经放进「外观」里了。拖进一张猫咪照片，或点「自己捏一只」，调好后选「就用这只」。桌面上跟着鼠标跑的就是这只猫。

可以保存一只「我的猫」，换回预设后也能再选它。想继续改，点「花色定制」→「编辑我的猫」。照片只在这台 Mac 上处理，应用只保存花色参数。浅色毛发和复杂斑纹有时会认错，可以手动修正。

[首次领养](media/welcome.png)时可以选花色、起名字。以后想换花色、改名或调整大小，打开「外观」即可。点大猫试看动作，点右上角调色盘切换「奶油手账」和「薄荷掌机」。

<p align="center"><a href="media/settings.png"><img src="media/settings.png" width="47%" alt="奶油手账主题的跟随与互动面板"></a> <a href="media/playground.png"><img src="media/playground.png" width="47%" alt="薄荷掌机主题的陪它玩面板"></a></p>

在「跟随与互动」选闪电猫、跟屁猫或小笨猫，点「预览跟随」就能比较速度。跺脚、拖拎和滚轮打滚都能单独关闭。

- **互动音效默认关闭。** 点菜单栏爪印可以快速开关。在面板的「跟随与互动」里可以调音量、试听猫叫。
- **登录时启动默认关闭。** 在「跟随与互动」里点「登录与全屏」可开启。小猫默认会在常见播放器和演示软件全屏时躲起来，也可以选择所有全屏或关闭自动隐藏。

## 陪它玩

[16 秒看五种玩法](media/play.mp4) · [动作图解](media/poses.png)

| 试一试 | 小猫会做什么 |
| --- | --- |
| 轻点左键或右键 | 用对应的前爪跺一下。 |
| 按住左键拖动，停稳后松手 | 被拎起来，在松手处落地，再走回你身边。 |
| 拎稳后快速甩动，移动中松手 | 飞出去，滚几圈，再追上来。 |
| 上滚或下滚 | 向左或向右打滚。停下后自己跑回来。 |
| 按下滚轮中键 | 在原地吃完小鱼干，再追到鼠标旁。 |

系统指针一直保留，前台应用照常接收鼠标操作。小猫跑回来时，移动鼠标能让它转向，滚轮不会打断它。用触控板也能在面板的「陪它玩」里点卡片看五个动作。

<p align="center"><a href="media/play.mp4"><img src="media/play.png" width="660" alt="Mewtip 动作预览，点击查看 16 秒演示"></a></p>

## 开源与构建

Mewtip 用 Swift 和 AppKit 编写。想看看它怎么跑起来，可以从[动作逻辑](Sources/Motion.swift)和[小猫绘制](Sources/Art.swift)读起。想在自己的 Mac 上编译，请看[构建与测试指南](BUILDING.md)。

鼠标位置、按键和滚轮事件用于驱动小猫的动作。全屏隐藏会检查前台应用和窗口范围。这些处理都在本机完成，昵称和偏好保存在本机。

代码采用 [GPL-3.0-only](LICENSE)，允许商用。分发时请遵守许可条款。音效来源、品牌与演示素材的说明见 [NOTICE](NOTICE.md)。

## English

[Illustrated setup guide](INSTALL.md#english) · [Watch the 12-second cursor demo](media/mewtip.mp4) · [See five interactions](media/play.mp4)

Mewtip is a little desktop cat for **Apple silicon or Intel Macs running macOS 14 or later**. Move your pointer and your cat trots after it. Take a break and it might stretch, groom a paw or curl up for a nap. Pick one of six coats and three follow speeds. Your pointer stays visible and your clicks still reach the app you’re using.

Mewtip was inspired by Bitan Paul’s *Cat Cursor* and modeled on my own black cat.

[Download Mewtip 0.19.4 (39) Universal](https://github.com/xiaofengG0805/Mewtip/releases/download/v0.19.4-39/Mewtip-0.19.4-39-macOS-universal.zip), unzip the file, then drag `Mewtip.app` to Applications. If upgrading, quit the previous version before replacing it. Choose a coat and a name when you first launch it. Click the menu bar paw → 打开面板… to open the control panel. The interface is in Chinese. The Intel build was tested under Rosetta only.

- **外观** lets you rename your cat, change its coat and size, and preview an animation. Use the palette button to switch themes.
- **跟随与互动** lets you preview each follow speed, customize mouse gestures, and adjust sound volume. Sounds are off by default. Open 登录与全屏 to enable launch at login or change when your cat hides in full screen.
- **陪它玩** shows five interactions you can replay, even with a trackpad.

This preview build uses an ad hoc signature. It hasn’t been notarized by Apple or tested on another Mac. macOS may block the first launch. Check the download source and file integrity before opening. [Apple’s guide to safely opening apps](https://support.apple.com/en-us/102445)

Click to stamp a paw, drag and release gently to set your cat down, or flick and release to send it tumbling. Scroll up to roll left and down to roll right. Press the middle mouse button to offer a fish. Your cat will finish eating, then follow the pointer to its new position.

**[Coat editor beta](Beta/CoatStudio/#english)** is built into Mewtip. Open **外观 → 花色定制**, drop in a photo or choose **自己捏一只** to start manually. Click **就用这只** to update your desktop cat. Mewtip saves one custom design locally. Select **我的猫** to switch back to it, or **编辑我的猫** to edit it. Photo analysis runs on your Mac. Only the coat settings are saved.

[Explore the Swift source](Sources) · [Build and test](BUILDING.md#english) · [GPL-3.0-only](LICENSE) · [Credits and media](NOTICE.md)

Pointer and scroll input, full-screen detection and preferences are handled on your Mac.

[All releases](https://github.com/xiaofengG0805/Mewtip/releases) · [反馈问题 / Report an issue](https://github.com/xiaofengG0805/Mewtip/issues)
