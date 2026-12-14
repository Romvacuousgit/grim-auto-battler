# Ashmarch

A grim low-fantasy auto-battler. Godot **4.8 stable**, GDScript. Windows is the first platform. One Mage, one act, real-time cooldown items on a side-on 3D lane.

## Run

1. Install [Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/).
2. Open this folder as a project (or `godot --path .`).
3. Press F5.

New Run → Mage → pick 1 of 3 starter items → the Threshold Rat → the map.

- **Esc** pauses a fight (resume, restart, abandon).
- **F9** is the debug menu (restart, speed, instant win, new seed).
- There is no walking. The hero stands. Enemies come to the lane.
- Life refills after every fight. Rest sites and elites offer a skill, a permanent passive that takes no slot. Shops sell skills on a shelf that a reroll does not touch.
- The board grows from 5 to 10 slots. The stash is always 10, packed to the left. The Whetstone raises one item you click. Discarding pays nothing.

## Test

Headless, with [GUT](https://github.com/bitwes/Gut) (vendored in `addons/gut`):

```bash
godot --headless --path . --import
godot --headless --audio-driver Dummy --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

The suite checks fight determinism, that dead fighters and 0-damage items never deal damage, the level/slot curve, the starter-offer count, and map rules (trainer on row 7, rest and shop counts, reachability).

## Build a Windows export

1. Download the 4.8 stable export templates and install them (Editor → Manage Export Templates, or unpack into `~/.local/share/godot/export_templates/4.8.stable/`).
2. Project → Export → Windows Desktop, or:

```bash
mkdir -p build/windows
godot --headless --path . --export-release "Windows Desktop" build/windows/Ashmarch.exe
```

CI does this on every pull request and uploads `Ashmarch-windows.zip`. A tag `v*` also attaches that zip to a GitHub Release.

## Layout

| Path | Role |
|---|---|
| `sim/` | Deterministic combat, map, and run. No scene tree. |
| `data/` | Items, enemies, and tunable rules (JSON). |
| `presentation/` | Menus, map, board, shop, and the 3D fight. |
| `assets/` | Starter art kit. Licenses in `assets/LICENSES.md` and `CREDITS.md`. |
| `tests/` | GUT cases. |
| `docs/DESIGN.md` | Short design note. The full doc is still coming. |

## Credits

Icons by Lorc, Delapouite, sbed, Willdabeast, and DarkZaitzev (game-icons.net, CC BY 3.0). Fonts are SIL OFL. Other art is CC0. See the Credits screen and `CREDITS.md`.
