# painter

在大地图上给地板、墙、旗帜、家具、雕像和机关逐格上色，做一幅小地图也能看到的像素画。建筑在场景里的外观和用途保持原样。

**简体中文** · [English](README.en.md) · [下载最新版](https://github.com/SiRanOvO/TinkerlandsPainter/releases/latest) · [更新日志](https://github.com/SiRanOvO/TinkerlandsPainter/releases)

适用于 Windows Steam 正式版，仅支持单人模式，无需前置。

## 画第一笔

1. 在[最新发布页](https://github.com/SiRanOvO/TinkerlandsPainter/releases/latest)的 **Assets** 中下载 `painter_1.0.0.zip`。退出游戏，将 ZIP 原样放入 Tinkerlands 安装目录下的 `mods` 文件夹，只保留一份。进入单人世界，先铺一小块木地板。
2. 按 **M** 打开大地图，点击右上角的 **绘画模式**。用左键拖图，滚轮缩放。
3. 右键点击一格，或按住右键拖出矩形。松开后会出现调色窗口。
4. **窗口开着时，可以继续右键点选或框选其他位置。** 窗口右上角显示选中格数，重复选中的格子只算一次。选区跳过普通草地和未探索区域。要选窗口挡住的格子，可以在窗口外用左键拖动地图。
5. 输入 R、G、B，各项范围为 0 到 255。点击输入框或用 `Tab` 切换，`Shift + Tab` 回到上一项。追加选区会保留输入值。按 `Enter` 或点击 **上色**，一次涂完所有选中的格子。按 `Esc` 或点击 **取消** 放弃整次选择。

同一张大桌子的各格可以涂成不同颜色。调色窗口优先显示选区内第一格已有的配色。为新格子上色时会沿用上次使用的颜色。

## 擦除与保存

- 拆掉实体就会擦掉它的配色。原地重放同一种家具会使用默认颜色。染过色的地板被家具盖住后，拆掉家具会露出原来的地板色。
- 关掉绘画模式或合上地图即可结束绘画。下次打开大地图时可以重新开启。绘画时右键用于选区，关掉后交还给地图和其他 Mod。
- 绘画模式开关只影响操作。普通大地图和小地图都按输入的 RGB 显示配色，人物和路标图标仍显示在画作上方。
- 配色随世界保存，按岛屿、区域分别记录。存档中不会替换原版建筑或地图底图。拆除时需启用此 Mod 才能记录拆除事件。

作者 [SiRanOvO](https://github.com/SiRanOvO) · [反馈问题](https://github.com/SiRanOvO/TinkerlandsPainter/issues) · [构建说明](BUILDING.md) · [SiRanLib 许可](third_party/LICENSE-SiRanLib.txt)
