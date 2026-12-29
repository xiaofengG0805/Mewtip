# 构建 Mewtip

[English](#english) · [GitHub 主页](https://github.com/xiaofengG0805/Mewtip) · [许可](LICENSE) · [资源说明](NOTICE.md)

灵感来自 Bitan Paul 的《Cat Cursor》，小猫的原型是我家的黑猫。

## 在 Mac 上编译

使用 Apple 芯片 Mac、macOS 14 或更新版本，在原生 arm64 终端里操作。需要带 Swift 编译器和 macOS SDK 的 Xcode 或 Command Line Tools。本次使用 Apple Swift 6.3.1。没有第三方包依赖。

如果已解压源码包，进入包含 `build.sh` 的目录，跳过前两行。

```sh
git clone https://github.com/xiaofengG0805/Mewtip.git
cd Mewtip
zsh build.sh
```

构建时会运行运动自检、绘制各尺寸图标并执行本地签名。所有产物放在 `build/` 下。运行 `open build/Mewtip.app` 即可打开。要测试自己编译的版本，请先从菜单栏爪印退出旧版。两个版本共享偏好和单实例保护。

## 花色定制（测试版）

[单独构建花色编辑器](Beta/CoatStudio/)。在本仓库根目录运行 `python3 Beta/CoatStudio/build.py`。常规的 `zsh build.sh` 只构建桌面应用。两者可分开使用。

## 复测

以下第一条命令运行五组模拟测试，无需启动桌面小猫。后两条命令用于已登录的图形会话，会短暂显示面板或领养动画。自检使用独立偏好，不修改登录项。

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

公开源码基于 0.19.3 构建 37。为方便分发，整理了目录、构建脚本和许可文件，并将面板自检中的示例昵称改为「豆包」。桌面动作、绘制和音效沿用发布版。自行编译的文件与已发布安装包的校验值会有不同。

## English

The [coat editor beta](Beta/CoatStudio/#english) builds separately with `python3 Beta/CoatStudio/build.py`. The desktop build does not include it.

Mewtip was inspired by Bitan Paul’s *Cat Cursor* and modeled on my own black cat.

Use an Apple silicon Mac running macOS 14 or later, a native arm64 shell, and Xcode or Command Line Tools with Swift and the macOS SDK. This release was tested with Apple Swift 6.3.1. No third-party packages are needed.

1. Clone the repository or extract the source archive. In the directory containing `build.sh`, run `zsh build.sh`. It checks motion, generates icons and signs the app locally.
2. Quit any running copy before using `open build/Mewtip.app`. Builds share preferences and a single-instance lock.
3. Run `zsh Tests/check.sh` for simulated gestures, full-screen rules, display layouts, cross-display feeding and stress tests. For the panel and adoption checks, use the two executable commands above in a logged-in graphical session. Keep the test windows visible. They use isolated preferences.

The published source is based on 0.19.3 build 37. It reorganizes the build, includes license files and uses a generic nickname in the panel self-test. Local builds will have a different checksum from the original download.
