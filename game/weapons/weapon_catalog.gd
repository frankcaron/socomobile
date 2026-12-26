class_name WeaponCatalog
## Every gun in the game, in the order the armory shows them. Add new guns here.

const SIDEARM := &"usp"

const ALL: Array[WeaponStats] = [
	preload("res://game/data/weapons/usp.tres"),
	preload("res://game/data/weapons/nova.tres"),
	preload("res://game/data/weapons/mp5.tres"),
	preload("res://game/data/weapons/famas.tres"),
	preload("res://game/data/weapons/ak47.tres"),
	preload("res://game/data/weapons/awp.tres"),
]


static func find(id: StringName) -> WeaponStats:
	for stats in ALL:
		if stats.id == id:
			return stats
	return null
