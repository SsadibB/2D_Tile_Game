# Editing Dawnbrand in Godot

| To change | Open |
| --- | --- |
| A level | `Levels/level_01.tscn` to `level_40.tscn` (40 is the final boss) |
| The main menu ground, hero and sword | `Scenes/main_menu.tscn` |

Switch to the **2D** view, save with Ctrl+S, then press **F5**.

## Inside a level

- **Tiles**: ground and special blocks. Select it and paint in the TileMap panel.
  The first tile source is solid ground, drawn exactly as you paint it. The second
  holds, in order: bridge, spikes, water/lava, cracked floor, thorns, red block,
  blue block.
- **Decor** and **Trees**: scenery with no collision. Paint freely.
- **Things**: enemies, coins and puzzle pieces. Drag them; their position is at
  the feet. Ctrl+D duplicates one. Settings are in the Inspector.
- **Gates**: the barred doors. Drag left or right. The hint and the solution are
  in the Inspector. A piece belongs to a gate when its `group` matches the gate's `id`.
- The top node holds the level's name, theme, goal and opening dialogue.

Pieces in a puzzle row are numbered from 0 (`number`). Solutions on a gate count
from 1. Keep each group numbered without gaps.

The floor surface is the top of tile row 11 (y = 176). Levels are 14 rows tall.

Menu buttons, the sky, the castle and the logo are drawn by code
(`Scripts/game.gd` and `Scripts/menu_scene.gd`).

## Story and skills

- Each level's opening scene is the `intro` list on its top node (`SPEAKER|words`).
  Portraits appear for SADIB, SABRINA, SOL, UMBRA, HERMIT and KING SLIME.
- The prologue and endings are in `Scripts/levels.gd`.
- Portraits are drawn in `Scripts/portraits.gd`, one letter per pixel.
- Skill names, costs and descriptions are in `Scripts/skills.gd`.

## Credits

Dawnbrand is developed by Md. Samirul Islam (Nakama Studio).
