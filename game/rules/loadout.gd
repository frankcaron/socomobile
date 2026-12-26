class_name Loadout
extends RefCounted
## Guns owned this run and their upgrades. The sidearm is always owned; one primary is carried.

signal changed

const NO_PRIMARY := &""

var primary := NO_PRIMARY

## Gun id -> { Upgrades.Track: level }
var _guns := { WeaponCatalog.SIDEARM: {} }


func owns(id: StringName) -> bool:
	return _guns.has(id)


## Adds a gun and carries it.
func add(id: StringName) -> void:
	if not owns(id):
		_guns[id] = {}
	equip(id)


## Carries an owned gun as the primary. The sidearm is always carried already.
func equip(id: StringName) -> void:
	if owns(id) and id != WeaponCatalog.SIDEARM:
		primary = id
	changed.emit()


func levels(id: StringName) -> Dictionary:
	return _guns.get(id, {})


func level(id: StringName, track: Upgrades.Track) -> int:
	return levels(id).get(track, 0)


func upgrade(id: StringName, track: Upgrades.Track) -> void:
	if not owns(id) or level(id, track) >= Upgrades.MAX_LEVEL[track]:
		return
	_guns[id][track] = level(id, track) + 1
	changed.emit()


func to_data() -> Dictionary:
	var guns := {}
	for id: StringName in _guns:
		guns[String(id)] = _guns[id].duplicate()
	return { "primary": String(primary), "guns": guns }


## Skips anything the current game doesn't know, so old saves survive balance changes.
static func from_data(data: Dictionary) -> Loadout:
	var loadout := Loadout.new()
	var guns: Dictionary = data.get("guns", {})
	for key: String in guns:
		if WeaponCatalog.find(key) == null:
			continue
		var saved: Dictionary = guns[key]
		var kept := {}
		for track: int in Upgrades.Track.values():
			var saved_level := clampi(int(saved.get(track, 0)), 0, Upgrades.MAX_LEVEL[track])
			if saved_level > 0:
				kept[track] = saved_level
		loadout._guns[StringName(key)] = kept
	var saved_primary := StringName(str(data.get("primary", "")))
	if saved_primary != WeaponCatalog.SIDEARM and loadout.owns(saved_primary):
		loadout.primary = saved_primary
	return loadout
