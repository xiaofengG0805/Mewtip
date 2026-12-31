# 构建 Mewtip

[English](#english) · [GitHub 主页](https://github.com/xiaofengG0805/Mewtip) · [许可](LICENSE) · [资源说明](NOTICE.md)

灵感来自 Bitan Paul 的《Cat Cursor》，小猫的原型是我家的黑猫。

## 在 Mac 上编译

在 macOS 14 或更新版本上构建。脚本分别编译 arm64 和 x86_64，再用 lipo 合并为通用应用。需要带 Swift 编译器和 macOS SDK 的 Xcode 或 Command Line Tools。构建时还需要 Python 3.9 或更高版本，仅用标准库。本次使用 Apple Swift 6.3.1。没有第三方包依赖。

如果已解压源码包，进入包含 `build.sh` 的目录，跳过前两行。

```sh
git clone https://github.com/xiaofengG0805/Mewtip.git
cd Mewtip
zsh build.sh
```

构建时会运行运动自检、绘制各尺寸图标并执行本地签名。所有产物放在 `build/` 下。运行 `open build/Mewtip.app` 即可打开。要测试自己编译的版本，请先从菜单栏爪印退出旧版。两个版本共享偏好和单实例保护。

## 花色定制（测试版）

运行上面的命令即可得到一个完整的 Mewtip.app。[编辑器](Beta/CoatStudio/)使用随应用打包的离线页面、系统 WebKit 和 Apple Vision。[构建脚本](Beta/CoatStudio/build.py)从同一份 [paths.json](Beta/CoatStudio/Web/paths.json) 生成网页预览和 Swift 绘制路径。[CustomCoat.swift](Sources/CustomCoat.swift) 校验并保存花色，桌面跟随和面板共用绘制代码。安装成品无需 Python。

## 复测

以下第一条命令运行当前终端架构的五组模拟测试，无需启动桌面小猫。后两条命令用于已登录的图形会话，会短暂显示面板或领养动画。自检使用独立偏好，不修改登录项。

```sh
zsh Tests/check.sh
build/Mewtip.app/Contents/MacOS/Mewtip --check
build/Mewtip.app/Contents/MacOS/Mewtip --check-adoption
```

测试包含鼠标手势、全屏隐藏、多屏布局、跨屏喂鱼和随机连续操作。领养自检检查定时展开过程，请保持测试窗口可见。测试失败时请附上系统版本、芯片、显示器布局、复现步骤和最后几行输出，分享前请去掉个人信息。

## 代码入口

| 文件 | 用途 |
| --- | --- |
| [main.swift](Sources/main.swift) | 菜单栏、透明浮窗、输入与刷新 |
| [Motion.swift](Sources/Motion.swift) · [Art.swift](Sources/Art.swift) | 跟随、肢体和尾巴运动、交互状态与绘制 |
| [Settings.swift](Sources/Settings.swift) · [PanelArt.swift](Sources/PanelArt.swift) · [Play.swift](Sources/Play.swift) | 控制面板、主题和互动演示 |
| [Adoption.swift](Sources/Adoption.swift) · [Sounds.swift](Sources/Sounds.swift) | 首次领养、音效触发与播放 |
| [Desktop.swift](Sources/Desktop.swift) · [SingleInstance.swift](Sources/SingleInstance.swift) | 全屏隐藏、登录设置、重复启动保护 |
| [Preview.swift](Sources/Preview.swift) | 图标生成、运动回放与自检 |

本版为 0.19.4，构建号 39。自行编译的文件与已发布安装包的校验值可能不同。

## English

The [coat editor beta](Beta/CoatStudio/#english) ships inside Mewtip. The build uses Python 3.9+ (standard library only) to generate the offline editor and Swift paths from the same vector artwork. No Python installation is needed to run the app.

Mewtip was inspired by Bitan Paul’s *Cat Cursor* and modeled on my own black cat.

The build combines arm64 and x86_64 with lipo. Use macOS 14 or later and Xcode or Command Line Tools with Swift and the macOS SDK. This release was tested with Apple Swift 6.3.1. No third-party packages are needed.

1. Clone the repository or extract the source archive. In the directory containing `build.sh`, run `zsh build.sh`. It checks motion, generates icons and signs the app locally.
2. Quit any running copy before using `open build/Mewtip.app`. Builds share preferences and a single-instance lock.
3. Run `zsh Tests/check.sh` for simulated gestures, full-screen rules, display layouts, cross-display feeding and stress tests. For the panel and adoption checks, use the two executable commands above in a logged-in graphical session. Keep the test windows visible. They use isolated preferences.

This source builds Mewtip 0.19.4 (39). Checksums of local builds may differ from the published download.
