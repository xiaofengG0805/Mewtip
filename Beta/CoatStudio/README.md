# Mewtip 花色定制（测试版）

[下载 Mewtip](https://github.com/xiaofengG0805/Mewtip/releases/latest) · [构建与测试](../../BUILDING.md) · [English](#english)

从 Mewtip 0.19.4 开始，花色定制和桌面小猫一起安装。从菜单栏的爪印打开面板，点「外观」右侧的「花色定制」。六款预设仍可直接点选。

## 用照片或手动定制

1. 选择或拖入一张光线均匀、脸和身体花纹都清楚的单猫照片，建议使用 JPG、PNG 或 HEIC，文件不超过 36 MB。也可以点「自己捏一只」，从八种基础花色开始。
2. 如果识别的花色不合适，点「换花色」手选。局部不对可以点「微调细节」，调整眼睛、耳朵、尾巴、爪子和花斑。切换「站立」和「坐下」看看效果。
3. 点「就用这只」回到面板，桌面小猫立即换装。切换预设后，点「我的猫」就能换回来。想继续改，打开「花色定制」后点「编辑我的猫」。

每台 Mac 的当前用户可保存一个定制花色。用新设计替换时需要确认。关掉定制窗口会丢弃本次参考照和未应用的修改。

## 照片与识别

[本机识别](Vision.swift)使用 Apple Vision，无需账号、API 密钥或另下模型。浅橘毛容易被认成白爪，白底小色块、长毛和复杂花斑也可能还原不准。多只猫、逆光、遮挡和过远的主体可能需要手选。

[定制窗口](App.swift)由主应用按需创建，使用 WebKit 加载内置页面。照片不上传。保存时只接受经过校验的[花色参数](../../Sources/CustomCoat.swift)，原图和文件路径不会写入花色。预览与[桌面绘制](../../Sources/Art.swift)共用[花纹轮廓](Web/paths.json)。仓库和安装包不附带测试照片。

## English

Mewtip 0.19.4 includes the coat editor beta. In **外观 → 花色定制**, drop in one well-lit cat photo or choose **自己捏一只** for eight starting coats. Use **换花色** to correct a suggestion and **微调细节** to edit markings. Click **就用这只** to update your desktop cat.

One design is saved locally. Choose **我的猫** after switching presets, or reopen the editor and select **编辑我的猫** to continue. Closing the editor discards the reference image and unapplied changes. On-device Apple Vision may miss small patches or mistake pale fur for white paws.

[GPL-3.0-only](../../LICENSE) · [Credits](../../NOTICE.md)
