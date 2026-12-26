class_name Upgrades
## Per-gun upgrades. Every level also shows on the gun's model and icon.

enum Track { BARREL, MAGAZINE, GRIP, OPTIC }

const NAMES := {
	Track.BARREL: "Barrel",
	Track.MAGAZINE: "Magazine",
	Track.GRIP: "Grip",
	Track.OPTIC: "Optic",
}
const EFFECTS := {
	Track.BARREL: "+15% damage",
	Track.MAGAZINE: "+40% rounds",
	Track.GRIP: "-35% recoil",
	Track.OPTIC: "-50% aim spread",
}
const MAX_LEVEL := { Track.BARREL: 3, Track.MAGAZINE: 1, Track.GRIP: 1, Track.OPTIC: 1 }

const DAMAGE_PER_LEVEL := 0.15
const MAGAZINE_BONUS := 0.4
const RECOIL_FACTOR := 0.65
const AIM_SPREAD_FACTOR := 0.5

## First-level price as a share of the gun's price.
const PRICE_SHARE := { Track.BARREL: 0.4, Track.MAGAZINE: 0.3, Track.GRIP: 0.3, Track.OPTIC: 0.25 }
const PRICE_GROWTH := 1.6
## Cheap guns are priced as if they cost this much.
const PRICE_FLOOR := 300


## Price of going from `level` to the next one.
static func price(stats: WeaponStats, track: Track, level: int) -> int:
	var base := maxi(stats.price, PRICE_FLOOR) * float(PRICE_SHARE[track])
	return int(snappedf(base * pow(PRICE_GROWTH, level), 10.0))


## `levels` maps Track to level. Returns a new resource; the original is never changed.
static func apply(stats: WeaponStats, levels: Dictionary) -> WeaponStats:
	var result: WeaponStats = stats.duplicate()
	result.damage *= 1.0 + DAMAGE_PER_LEVEL * int(levels.get(Track.BARREL, 0))
	if levels.get(Track.MAGAZINE, 0) > 0:
		result.magazine_size = ceili(stats.magazine_size * (1.0 + MAGAZINE_BONUS))
	if levels.get(Track.GRIP, 0) > 0:
		result.recoil_scale *= RECOIL_FACTOR
	if levels.get(Track.OPTIC, 0) > 0:
		result.aim_spread_degrees *= AIM_SPREAD_FACTOR
	return result
