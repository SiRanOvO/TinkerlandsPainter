# painter

Paint individual tiles on the world map and see your pixel art on the minimap. Floors, walls, banners, furniture, statues and mechanisms keep their appearance and behavior in the world.

[简体中文](README.md) · **English** · [Download the latest version](https://github.com/SiRanOvO/TinkerlandsPainter/releases/latest) · [Release notes](https://github.com/SiRanOvO/TinkerlandsPainter/releases)

For the stable Steam version of Tinkerlands on Windows. Single-player only. No other mods required.

## Paint your first tile

1. Download `painter_1.0.0.zip` from **Assets** on the [latest release page](https://github.com/SiRanOvO/TinkerlandsPainter/releases/latest). Close the game and put the ZIP in the `mods` folder of your Tinkerlands installation without extracting it. Keep only one copy. Enter a single-player world and lay a small patch of wooden flooring.
2. Press **M** and turn on **painter** in the upper right. Left-drag to pan and use the wheel to zoom.
3. Right-click one tile or hold the right button and drag a rectangle. Release to open the color dialog.
4. **Keep right-clicking or right-dragging to add more tiles while the dialog is open.** The count in the top right includes each tile once. Bare grass and unexplored areas are skipped. Left-drag the map outside the dialog to reach tiles behind it.
5. Enter R, G and B values from 0 to 255. Click a field or use `Tab` and `Shift + Tab` to move between fields. Adding tiles keeps your entries. Press `Enter` or click **Apply** to color the entire selection. Use `Esc` or **Cancel** to discard it.

You can give each tile of a large table a different color. The dialog shows the first eligible tile’s existing paint when available. For unpainted tiles it reuses your last color.

## Erasing and saving

- Remove the object to erase its paint. Placing the same furniture again gives it its original color. Removing furniture over a painted floor reveals the floor’s color.
- Switch painter off or close the map to finish. You can turn it back on next time you open the map. Turning it off releases right-click for other map controls and mods.
- The world map and minimap display your chosen RGB colors with painter on or off. Character icons and map pins remain visible over the artwork.
- Paint is saved with the world, separately for each island and region. The original buildings and base map stay intact. Keep the mod loaded when removing objects so it can register the removal.

By [SiRanOvO](https://github.com/SiRanOvO) · [Report an issue](https://github.com/SiRanOvO/TinkerlandsPainter/issues) · [Build instructions](BUILDING.md) · [SiRanLib license](third_party/LICENSE-SiRanLib.txt)
