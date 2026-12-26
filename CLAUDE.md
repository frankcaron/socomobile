# Working in this repo

Third-person wave-survival shooter for iPhone. Godot 4.8, GDScript only. A passion project: favour fun and small scope over infrastructure. Design intent and the roadmap are in `docs/DESIGN.md`; keep that file current when a decision changes.

## Layout

- `game/rules/`: plain classes with no nodes (health, wallet, shop, wave curves, weapon timing). Unit tested.
- `game/data/`: stat types and their `.tres` values. Balance changes belong here or in `wave_rules.gd` and `shop.gd`.
- `game/input/`: `PlayerIntent`, plus the touch and desktop readers that write to it.
- `game/actors/`, `game/combat/`, `game/arena/`, `game/ui/`: scenes with their scripts beside them.
- `game/game.gd`: the only place that connects these parts. No autoloads.
- `tests/`: `unit.gd` for rules, `touch.gd` for touch controls, `playthrough.gd` for the bot.

## Conventions

- Type everything; untyped declarations warn.
- `Player` reads only `PlayerIntent`, never `Input`. That is what lets touch, keyboard and the bot share one code path.
- Godot emulates mouse events from touches. Never bind a mouse button in the input map, or every tap will fire the gun.
- Physics layers: 1 world, 2 player, 3 enemy.
- Build maps from `Block` instances. The navmesh bakes on load.
- Commit the `.uid` and `.import` files Godot creates. Never commit `export_presets.cfg`.
- Record the source and licence of every third-party asset in `docs/ASSETS.md`. This repo is public, so only add assets that allow redistribution.

## Before pushing

Run `scripts/test.sh` (set `GODOT` if it can't find the binary). Headless runs can't judge look, touch feel or frame rate: say so, and ask for a device check when a change affects them.
