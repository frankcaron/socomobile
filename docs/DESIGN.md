# Design

## The game

You are one soldier holding a compound. Waves attack, each larger and tougher than the last. Kills and cleared waves pay cash. Between waves you have twenty seconds to choose: spend it, push on, or extract and bank it. Die, and you lose everything you carried.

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
| Enemy health | 75, +12% each wave | `game/data/grunt.tres`, `wave_rules.gd` |
| Cash | $50 a kill; $100 a wave, +$50 each wave | `enemy_stats.gd`, `wave_rules.gd` |
| Shop | Ammo $100, medkit $150, damage +20% from $300 (x1.6 each) | `game/rules/shop.gd` |
| Rifle | 25 damage, double to the head, 30 rounds | `game/data/weapon_stats.gd` |

## Roadmap

Each milestone ends with a build on the phone and an honest answer to its question. A "no" means fixing that before moving on.

| | Scope | Question |
| --- | --- | --- |
| **M0 Greybox loop** (now) | Move, aim, shoot, waves, cash, shop, extraction | Does it run, end to end? |
| **M1 Feel** | Tune touch controls, aim assist, recoil, sound, hit reactions, frame rate on device | Is shooting one enemy fun? |
| **M2 Link** | Two phones join one game over Wi-Fi, greybox only | Does shooting stay responsive for the player who joins? |
| **M3 Tactics** | Crouch, cover, flanking enemies, a second enemy type | Do you win by moving well? |
| **M4 Progression** | More weapons and upgrades to spend banked cash on | Do you want one more run? |
| **M5 Look** | Real characters, animation, one finished map | Would you show it to a friend? |

M2 comes early because co-op changes who owns every enemy, bullet and dollar. Proving it on a small game is far cheaper than retrofitting a large one.

M1 comes before art on purpose: animation and models are the most expensive work here, and they can't rescue controls that feel wrong.

## Decisions

- **Godot 4.8, Mobile renderer.** Free, text-based scenes, built-in navigation and animation blending.
- **Landscape only.**
- **Hitscan bullets.** Cheap and predictable at these ranges.
- **Placeholder art** until M5.
- **Cash carries over only if you survive.** You can extract after any cleared wave. A run takes your whole bank in, and death empties it. Damage upgrades last one run.
- **Quitting mid-run restores the bank you started with.** iOS can close a backgrounded app, and a phone call shouldn't cost your savings. The price is that force-quitting dodges a death.
- **Co-op is nearby only, over Wi-Fi.** No servers, accounts or matchmaking. One phone hosts and decides every hit and payout; the other sends its `PlayerIntent`.
- **Two players at most, sharing one wallet.** Either can spend from it. Because the cash is shared, both extract together or neither does.
- **No Bluetooth.** iOS no longer offers peer-to-peer Bluetooth ([Apple engineer, 2025](https://developer.apple.com/forums/thread/809565)).

## Co-op plan

1. **Same Wi-Fi network or a phone's hotspot**, using Godot's built-in ENet networking. Joining by address is enough for M2. The iOS build must declare why it uses the local network.
2. **No network at all**, using Apple's peer-to-peer Wi-Fi. This needs a native Swift plugin around Network framework, so it waits until step 1 is fun. Avoid Multipeer Connectivity: [Xcode 27 deprecates it](https://developer.apple.com/documentation/technotes/tn3213-moving-from-multipeer-connectivity-to-network-framework).

Code that assumes one player today: `Enemy.target`, `WaveDirector._player`, and `Game`, which owns one player, wallet and HUD.

## Open questions

- In co-op, whose savings go into the shared wallet, and who banks what at extraction? Proposal: pool both banks, split evenly on the way out.
- Can you revive a downed teammate? Proposal: yes, and the run is lost only when both are down.
- How realistic is the tone?
