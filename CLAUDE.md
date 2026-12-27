# Working in this repo

Third-person wave-survival shooter for iPhone. Godot 4.8, GDScript only. A passion project: favour fun and small scope over infrastructure. Design intent and the roadmap are in `docs/DESIGN.md`; keep that file current when a decision changes.

## Layout

- `game/rules/`: plain classes with no nodes (health, wallet, shop, loadout, upgrades, wave curves, weapon timing). Unit tested.
- `game/data/`: balance values as `.tres` files. Tune here or in `wave_rules.gd`, `upgrades.gd` and `shop.gd`.
- `game/weapons/`: the gun catalog, models and icon drawing. `docs/DESIGN.md` says how to add a gun.
- `game/input/`: `PlayerIntent`, plus the touch, desktop and controller readers that write to it.
- `game/actors/`, `game/combat/`, `game/arena/`, `game/ui/`: scenes with their scripts beside them.
- `game/game.gd`: the only place that connects these parts. No autoloads.
- `tests/`: `unit.gd` for rules, `touch.gd` and `gamepad.gd` for controls, `playthrough.gd` for the bot.

## Conventions

- Type everything; untyped declarations warn.
- `Player` reads only `PlayerIntent`, never `Input`. That is what lets touch, keyboard, controller and the bot share one code path.
- Godot emulates mouse events from touches. Never bind a mouse button in the input map, or every tap will fire the gun.
- Every menu button must be reachable by D-pad. `tests/gamepad.gd` checks the armory.
- Physics layers: 1 world, 2 player, 3 enemy.
- Guns are `GunPart` outlines, and icons are drawn from the same outlines. Never add a separate icon image.
- Build maps from `Block` instances. The navmesh bakes on load.
- Commit the `.uid` and `.import` files Godot creates. Never commit `export_presets.cfg`.
- Record the source and licence of every third-party asset in `docs/ASSETS.md`. This repo is public, so only add assets that allow redistribution.

## Before pushing

Run `scripts/test.sh` (set `GODOT` if it can't find the binary). Headless runs can't judge look, touch feel or frame rate: say so, and ask for a device check when a change affects them.
