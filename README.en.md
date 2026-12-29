# painter

[简体中文](README.md) · **English** · [Download the latest version](https://github.com/SiRanOvO/TinkerlandsPainter/releases/latest) · [Release notes](https://github.com/SiRanOvO/TinkerlandsPainter/releases)

Choose a custom RGB color for each tile on the world map to create pixel art that also appears on the minimap. Floors, walls and furniture still look and work as usual in the game world.

For the stable Steam release on Windows. **Single-player only. No other mods required.**

## Installation

1. Download `painter_1.0.0.zip` from **Assets** on the [latest release page](https://github.com/SiRanOvO/TinkerlandsPainter/releases/latest).
2. Close the game and put the ZIP in the `mods` folder of your Tinkerlands installation. Leave it zipped and keep only one copy.

## Paint a floor

1. In a single-player world, lay down a few floor tiles or use an existing floor. Press **M** to open the world map and turn on **painter** in the upper right. Painting is off by default each time you open the world map.
2. Right-click one tile or hold the right mouse button and drag a rectangle. Release the button to open the **Map color** dialog.
3. **While the dialog is open, you can right-click more tiles or drag another rectangle.** Adding tiles keeps the RGB values you entered. The count in the upper right of the dialog includes each tile only once.
4. Enter a whole number from 0 to 255 for each of R, G and B. Check the color swatch, then click **Apply** or press `Enter` to paint every selected tile the same color. Click **Cancel** or press `Esc` to discard the selection.

Turning off painting mode restores the usual right-click controls and leaves your colors intact. Close the world map to see nearby artwork on the minimap. Character icons and map pins remain visible over the artwork.

## Selection and color controls

- You can paint floors, walls, banners, furniture, statues and mechanisms in explored areas. The selection skips bare grass and unexplored tiles. Painting is unavailable on the teleport map.
- Use the wheel to zoom. To pan, hold the left mouse button and drag anywhere outside the dialog. This lets you reach tiles hidden behind it.
- Click a field or use `Tab` and `Shift + Tab` to move between channels. The dialog shows the first selected tile’s paint color if it has one. Otherwise, it uses the last color you applied, or the tile’s base map color if you haven’t painted yet.
- You can color each tile of a large object separately. For example, paint a whole table, then use a lighter shade on its upper-left tile to add a highlight.

## Saving and erasing

Colors are saved with the world, separately for each island and region. If furniture covers a painted floor, painting that tile changes the furniture’s map color. Removing the furniture reveals the floor’s color again.

**Removing a floor tile or object erases its paint.** If you put it back in the same spot, it starts with its default color. Keep the mod enabled when removing objects. Painting mode can be off.

By [SiRanOvO](https://github.com/SiRanOvO) · [Report an issue](https://github.com/SiRanOvO/TinkerlandsPainter/issues) · [Build instructions](BUILDING.md) · [SiRanLib license](third_party/LICENSE-SiRanLib.txt)
