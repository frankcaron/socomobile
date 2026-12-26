# Design

## The game

You are one soldier holding a compound. Waves attack, each larger and tougher than the last. Kills and cleared waves pay cash. Twenty seconds between waves is all you get to spend it.

**Pillars**

1. **Position beats reflexes.** Enemies need a clear line to hit you, and standing still in the open is the usual way to die.
2. **Every wave is a spending decision.** Ammo, health and power compete for the same cash.
3. **Two thumbs, five minutes.** Playable on a phone in one sitting, with no action that needs a third finger.

## Starting numbers

These are first guesses. None has been tuned by a human playing on a phone.

| | Value | Where |
| --- | --- | --- |
| Enemies per wave | 4, then +2 each wave, at most 8 alive | `game/rules/wave_rules.gd` |
| Enemy health | 75, +12% each wave | `game/data/grunt.tres`, `wave_rules.gd` |
| Cash | $50 a kill; $100 a wave, +$50 each wave | `enemy_stats.gd`, `wave_rules.gd` |
| Shop | Ammo $100, medkit $150, damage +20% from $300 (x1.6 each) | `game/rules/shop.gd` |
| Rifle | 25 damage, double to the head, 30 rounds | `game/data/weapon_stats.gd` |

## Roadmap

Each milestone ends with a build on the phone and an honest answer to its question. A "no" means fixing that before moving on.

| | Scope | Question |
| --- | --- | --- |
| **M0 Greybox loop** (now) | Move, aim, shoot, waves, cash, shop | Does it run, end to end? |
| **M1 Feel** | Tune touch controls, aim assist, recoil, sound, hit reactions, frame rate on device | Is shooting one enemy fun? |
| **M2 Tactics** | Crouch, cover, flanking enemies, a second enemy type | Do you win by moving well? |
| **M3 Progression** | More weapons and upgrades, saved progress | Do you want one more run? |
| **M4 Look** | Real characters, animation, one finished map | Would you show it to a friend? |

M1 comes before art on purpose: animation and models are the most expensive work here, and they can't rescue controls that feel wrong.

## Decisions

- **Godot 4.8, Mobile renderer.** Free, text-based scenes, built-in navigation and animation blending.
- **Landscape only.**
- **Hitscan bullets.** Cheap and predictable at these ranges.
- **Placeholder art** until M4.

## Open questions

- Does cash carry over between runs, or does each run start from zero? Today it starts from zero.
- Solo only, or co-op later? Co-op would reshape the player and enemy code, so it should be decided before M2.
- How realistic is the tone?
