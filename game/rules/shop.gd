class_name Shop
extends RefCounted
## What cash buys between waves. Game applies the effect of consumables.

enum Item { AMMO, MEDKIT }

const NAMES := { Item.AMMO: "Refill ammo", Item.MEDKIT: "Medkit" }
const PRICES := { Item.AMMO: 100, Item.MEDKIT: 150 }

const MAXED := -1

var _wallet: Wallet
var _loadout: Loadout


func _init(wallet: Wallet, loadout: Loadout) -> void:
	_wallet = wallet
	_loadout = loadout


func can_afford(cost: int) -> bool:
	return _wallet.balance >= cost


func buy_item(item: Item) -> bool:
	return _wallet.spend(PRICES[item])


func buy_gun(stats: WeaponStats) -> bool:
	if _loadout.owns(stats.id) or not _wallet.spend(stats.price):
		return false
	_loadout.add(stats.id)
	return true


## MAXED when there is nothing left to buy.
func upgrade_price(stats: WeaponStats, track: Upgrades.Track) -> int:
	var level := _loadout.level(stats.id, track)
	if level >= Upgrades.MAX_LEVEL[track]:
		return MAXED
	return Upgrades.price(stats, track, level)


func buy_upgrade(stats: WeaponStats, track: Upgrades.Track) -> bool:
	var cost := upgrade_price(stats, track)
	if cost == MAXED or not _loadout.owns(stats.id) or not _wallet.spend(cost):
		return false
	_loadout.upgrade(stats.id, track)
	return true
