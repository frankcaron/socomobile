# Design

## The game

You are one soldier holding a compound. Waves attack, each larger and tougher than the last. Kills and cleared waves pay cash. Between waves you have 45 seconds to choose: spend it, push on, or extract and bank it. Die, and you lose everything you carried, guns included.

You can play solo or with one friend in the same room.

**Pillars**

1. **Position beats reflexes.** Enemies need a clear line to hit you, and standing still in the open is the usual way to die.
2. **Every wave is a bet.** Ammo, health and power compete for the same cash, and leaving now beats dying rich.
3. **Two thumbs, five minutes.** Playable on a phone in one sitting, with no action that needs a third finger.

## Starting numbers

These are first guesses. None has been tuned by a human playing on a phone.

| | Value | Where |
| --- | --- | --- |
| Enemies per wave | 4, then +2 each wave, at most 8 alive | `game/rules/wave_rules.gd` |
| Enemy health | 100, +12% each wave | `game/data/grunt.tres`, `wave_rules.gd` |
| Cash | $50 a kill, times the gun's bounty rate; $100 a wave, +$50 each wave | `enemy_stats.gd`, `wave_rules.gd` |
| Shop | Ammo $100, medkit $150 | `game/rules/shop.gd` |
| Upgrades | See below; prices scale with the gun | `game/rules/upgrades.gd` |
| Guns | See below | `game/data/weapons/*.tres` |

## Weapons

Inspired by Counter-Strike 2: distinct guns, recoil you can learn, inaccuracy while running, and bigger bounties for riskier guns. Damage, fire rate and magazine size start near CS2's figures. Prices are scaled to this game's economy. The shapes are original drawings; no Valve assets are used.

| Gun | Price | Bounty | Role |
| --- | --- | --- | --- |
| USP | Free | x1 | Sidearm, always carried, unlimited ammo |
| Nova | $250 | x2 | Nine pellets, short range |
| MP5 | $300 | x1.5 | Accurate on the move |
| FAMAS | $650 | x1 | Three-round bursts, very tight when aimed |
| AK-47 | $900 | x1 | Most damage per second, hardest recoil |
| AWP | $1,500 | x0.5 | One shot, one kill, slow |

You carry the USP and one primary. Guns you own can be swapped for free between waves. The gun you put away hangs on your back or hip, where the camera can see it.

| Upgrade | Levels | Effect | On the gun |
| --- | --- | --- | --- |
| Barrel | 3 | +15% damage each | Heavy barrel, gold band, gold crown |
| Magazine | 1 | +40% rounds | Bigger magazine; a drum on the AK |
| Grip | 1 | -35% recoil | Foregrip, laser or bipod |
| Optic | 1 | -50% aim spread | Red dot or scope |

**To add a gun:** draw its side profile as `GunPart` outlines in `game/weapons/models/`, add a `.tres` in `game/data/weapons/`, and list it in `weapon_catalog.gd`. The icon draws itself from the model. A unit test fails if a shape is duplicated or an upgrade doesn't show.

## Roadmap

Each milestone ends with a build on the phone and an honest answer to its question. A "no" means fixing that before moving on.

| | Scope | Question |
| --- | --- | --- |
| **M0 Greybox loop** (now) | Move, aim, shoot, waves, cash, shop, extraction | Does it run, end to end? |
| **M1 Feel** | Tune touch and controller controls, aim assist, recoil, sound, hit reactions, frame rate on device | Is shooting one enemy fun? |
| **M2 Link** | Two phones join one game over Wi-Fi, greybox only | Does shooting stay responsive for the player who joins? |
| **M3 Tactics** | Crouch, cover, flanking enemies, a second enemy type | Do you win by moving well? |
| **M4 Progression** | More guns, finishes and long-term goals for banked cash | Do you want one more run? |
| **M5 Look** | Real characters, animation, one finished map | Would you show it to a friend? |

M2 comes early because co-op changes who owns every enemy, bullet and dollar. Proving it on a small game is far cheaper than retrofitting a large one.

M1 comes before art on purpose: animation and models are the most expensive work here, and they can't rescue controls that feel wrong.

## Decisions

- **Godot 4.8, Mobile renderer.** Free, text-based scenes, built-in navigation and animation blending.
- **Landscape only.**
- **Hitscan bullets.** Cheap and predictable at these ranges.
- **Placeholder art** until M5.
- **Cash, guns and upgrades carry over only if you survive.** You can extract after any cleared wave. A run takes everything in, and death leaves you with a USP and no cash.
- **Quitting mid-run restores the bank you started with.** iOS can close a backgrounded app, and a phone call shouldn't cost your savings. The price is that force-quitting dodges a death.
- **Co-op is nearby only, over Wi-Fi.** No servers, accounts or matchmaking. One phone hosts and decides every hit and payout; the other sends its `PlayerIntent`.
- **Two players at most, sharing one wallet.** Either can spend from it. Because the cash is shared, both extract together or neither does. Both banks are pooled at the start and split evenly at extraction.
- **Teammates can revive each other.** A co-op run is lost only when both are down.
- **No Bluetooth.** iOS no longer offers peer-to-peer Bluetooth ([Apple engineer, 2025](https://developer.apple.com/forums/thread/809565)).

## Co-op plan

1. **Same Wi-Fi network or a phone's hotspot**, using Godot's built-in ENet networking. Joining by address is enough for M2. The iOS build must declare why it uses the local network.
2. **No network at all**, using Apple's peer-to-peer Wi-Fi. This needs a native Swift plugin around Network framework, so it waits until step 1 is fun. Avoid Multipeer Connectivity: [Xcode 27 deprecates it](https://developer.apple.com/documentation/technotes/tn3213-moving-from-multipeer-connectivity-to-network-framework).

Code that assumes one player today: `Enemy.target`, `WaveDirector._player`, and `Game`, which owns one player, wallet and HUD.

## Open questions

- In co-op, does each player keep their own guns? Assumed yes, with only cash shared.
- How realistic is the tone?
