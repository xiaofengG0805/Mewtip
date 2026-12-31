# Mewtip 安装与首次设置

[下载 Mac 通用版 0.19.4（39）](https://github.com/xiaofengG0805/Mewtip/releases/download/v0.19.4-39/Mewtip-0.19.4-39-macOS-universal.zip) · [首次打开被拦截](#首次打开被拦截) · [找到控制面板](#找到控制面板) · [常用设置](#常用设置) · [English](#english)

**Apple 芯片与 Intel Mac · macOS 14 或更高版本 · 中文界面**

同一个安装包适用于两种芯片。Intel 版本已通过 Rosetta 自检，尚未在 Intel 真机上验证。

不确定机型？点屏幕左上角的苹果菜单 →「关于本机」，查看芯片或处理器以及 macOS 版本。

## 安装或升级

1. 从[项目发行页](https://github.com/xiaofengG0805/Mewtip/releases/tag/v0.19.4-39)下载 **`Mewtip-0.19.4-39-macOS-universal.zip`**。安装只需要这一个文件，带 `source` 的源码包可以跳过。
2. 双击 ZIP 解压，把 **Mewtip.app** 拖到「访达」侧栏的「应用程序」。如果已自动解压，直接拖动应用即可。
3. 在「应用程序」里双击 **Mewtip**。看到小猫就可以直接[领养](#领养小猫)。

<p align="center"><img src="media/guide/install.png" width="720" alt="解压 ZIP，把解压出的 Mewtip 拖进应用程序，再从那里双击打开"></p>

**从旧版升级？** 替换前先点菜单栏爪印 →「退出 Mewtip」。原有昵称、花色和跟随偏好会保留，通常不需要重新领养。

## 首次打开被拦截

0.19.4 是本地签名的试用版，尚未经过 Apple 公证，也未在其他 Mac 上验证。先看清系统提示。

- **提示应用已损坏、将损坏电脑或检测到恶意软件**，请停止安装，按[苹果的安全说明](https://support.apple.com/zh-cn/102445)处理。
- **仅提示无法验证开发者，或 Apple 无法检查应用是否含恶意软件**，关闭提醒，核对安装包完整性。确认文件一致且信任来源后，再决定是否继续。

<details>
<summary>怎么核对安装包？展开查看 SHA-256 校验方法</summary>

保留原始 ZIP。如果它在「下载」文件夹里且没有改名，打开 Mac 的「终端」，粘贴下面这行并按回车。它只读取文件并计算校验值。

```sh
shasum -a 256 "$HOME/Downloads/Mewtip-0.19.4-39-macOS-universal.zip"
```

如果 ZIP 放在其他位置，输入 `shasum -a 256` 后加一个空格，把 ZIP 拖进终端窗口，再按回车。

输出开头的 64 位字符应与[发行页](https://github.com/xiaofengG0805/Mewtip/releases/tag/v0.19.4-39)中 **macOS-universal.zip** 的 SHA-256 完全一致。校验值不符或来源不明时，请停止安装。校验只能确认文件与发布包一致。

</details>

确认是第二种提示、来源可信且校验通过后，再按下面两步操作。

1. 打开苹果菜单 → **系统设置** → **隐私与安全性**，在右侧向下滚动到 **安全性**。
2. 确认拦截的是 **Mewtip**，点它旁边的 **仍要打开**，按系统提示验证身份并确认「打开」。

<p align="center"><img src="media/guide/security.png" width="720" alt="路径示意，仅适用于已核对且信任的未公证应用。在系统设置的隐私与安全性中，向下找到安全性，核对 Mewtip 后点仍要打开"></p>

**找不到「仍要打开」？** [苹果说明这个按钮只在尝试打开应用后的一小时内可用](https://support.apple.com/zh-cn/guide/mac-help/mh40616/mac)。若已超时，从「应用程序」再尝试打开一次，然后回到「隐私与安全性」。若 Mac 由单位管理，请联系管理员。无需关闭系统安全保护。

## 领养小猫

选一种花色，给小猫起名，或沿用默认的「小爪」。点 **领养它**，把鼠标移到桌面上，小猫就会跟过来。以后可以随时到「外观」里改名字、花色和大小。

<p align="center"><img src="media/welcome.png" width="360" alt="首次领养窗口，可以选择六种花色，在名字框下方点领养它"></p>

## 找到控制面板

点屏幕顶部的 **爪印 → 打开面板…**。Mewtip 常驻菜单栏，Dock 中没有图标。找不到爪印时，从「应用程序」再打开一次 Mewtip 就能回到面板。若显示「继续领养…」，先完成领养。

<p align="center"><img src="media/guide/menu.png" width="720" alt="菜单栏示意，点击爪印后第一项是打开面板，下方还有隐藏小爪、互动音效和退出 Mewtip"></p>

关掉面板后，小猫还会继续跟着你。想让它暂时休息，点爪印 →「隐藏小爪」。想让它回来，选「显示小爪」。这里会显示你给它起的名字。要完全关闭应用，选「退出 Mewtip」。

## 常用设置

**用默认设置就能开始。** 不需要预先开启「辅助功能」「输入监控」或「屏幕录制」。下面的选项都可以按需调整。

### 花色定制（测试版）

1. 打开面板的 **外观**。可以直接点六款预设，也可以点花色一栏右侧的 **花色定制**。安装包已包含这个功能。
2. 拖入或选择一张光线均匀、能看清脸和花纹的单猫照片。花色认错时点「换花色」，也可以从首页的「自己捏一只」开始。
3. 在「微调细节」里调整耳朵、眼睛、尾巴、局部特征和花斑。看看站立和坐下的效果，满意后点 **就用这只**，桌面小猫会跟着换装。
4. 想换回上次的定制花色，在「外观」里点 **我的猫**。要接着改，点 **花色定制 → 编辑我的猫**。只保存一个定制花色，换成新设计前会请你确认。

<p align="center"><a href="media/guide/coat-panel.png"><img src="media/guide/coat-panel.png" width="37%" alt="外观面板，花色定制按钮在六款预设右上方"></a> <a href="media/guide/coat-editor.png"><img src="media/guide/coat-editor.png" width="52%" alt="内置花色定制窗口，可拖入照片、自己捏一只或编辑我的猫"></a></p>

照片在本机处理。Mewtip 只保存应用过的花色参数。关掉定制窗口后，参考照和未应用的修改不会保留。浅色、遮挡和复杂斑纹可能影响识别。

### 跟随速度与声音

打开 **跟随与互动**，选一种速度，点「预览跟随」试试看。用触控板翻页时不想让小猫打滚，可以单独关闭「滚轮打滚」。

<p align="center"><img src="media/settings.png" width="510" alt="跟随与互动面板，包含三种速度、动作开关和底部的互动音效开关"></p>

「互动音效」默认关闭。开启后可以在这里调音量、点「试听」。也可以直接点菜单栏爪印 →「互动音效」快速开关。

### 登录时启动与全屏隐藏

在 **跟随与互动** 里点 **登录与全屏**，展开「桌面偏好」。

<p align="center"><img src="media/guide/desktop.png" width="510" alt="登录与全屏展开后的桌面偏好，登录时启动关闭，全屏隐藏选中影音与演示。示例中已手动开启互动音效"></p>

- **登录时启动** 默认关闭。想每次登录 Mac 都见到小猫，就打开它。若显示「需要系统批准」，再点一次开关，前往系统「登录项」确认 Mewtip。
- **全屏隐藏** 默认选「影音与演示」，常见播放器和演示软件全屏时，小猫会暂时躲起来。希望浏览器全屏时也隐藏，可以选「所有全屏」。想一直看见小猫，就选「关闭」。

[回到首页看动作玩法](README.md#陪它玩) · [反馈问题](https://github.com/xiaofengG0805/Mewtip/issues)

## English

1. On **macOS 14 or later (Apple silicon or Intel)**, [download the app ZIP](https://github.com/xiaofengG0805/Mewtip/releases/download/v0.19.4-39/Mewtip-0.19.4-39-macOS-universal.zip). Quit any older copy first. Unzip, drag Mewtip to Applications and launch it there.
2. This ad hoc signed preview is not notarized by Apple and has only been tested on Apple silicon, including the Intel build under Rosetta. Stop if macOS reports damage or malware. If macOS only says it cannot verify the developer or check the app, first verify the source and compare the ZIP’s SHA-256 with the [release](https://github.com/xiaofengG0805/Mewtip/releases/tag/v0.19.4-39). If you trust the app and choose to proceed, follow [Apple’s instructions](https://support.apple.com/en-us/102445) under **System Settings → Privacy & Security → Security → Open Anyway** for Mewtip.
3. Pick a coat and a name, then click **领养它**. Mewtip lives in the menu bar. Click the paw → **打开面板…** to open the panel. Open **跟随与互动** for speed, gestures and sound, then **登录与全屏** for login and full-screen options. Sound and launch at login are off by default.
4. Under **外观 → 花色定制** (beta), choose a photo or start manually. Click **就用这只** to apply the design to your desktop cat. Mewtip keeps one design on this Mac. You can select **我的猫** or reopen the editor and click **编辑我的猫**. The photo and unapplied changes are discarded when the editor closes.
