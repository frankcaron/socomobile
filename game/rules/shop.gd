class_name Shop
extends RefCounted
## What cash buys between waves. Prices only; Game applies the effects.

enum Item { AMMO, MEDKIT, DAMAGE }

const NAMES := {
	Item.AMMO: "Refill ammo",
	Item.MEDKIT: "Medkit",
	Item.DAMAGE: "Rifle damage +20%",
}
const BASE_PRICE := { Item.AMMO: 100, Item.MEDKIT: 150, Item.DAMAGE: 300 }
## Price multiplier applied per previous purchase.
const PRICE_GROWTH := { Item.AMMO: 1.0, Item.MEDKIT: 1.0, Item.DAMAGE: 1.6 }

var _wallet: Wallet
var _purchases := { Item.AMMO: 0, Item.MEDKIT: 0, Item.DAMAGE: 0 }


func _init(wallet: Wallet) -> void:
	_wallet = wallet


func price(item: Item) -> int:
	return roundi(BASE_PRICE[item] * pow(PRICE_GROWTH[item], _purchases[item]))


func can_afford(item: Item) -> bool:
	return _wallet.balance >= price(item)


func buy(item: Item) -> bool:
	# Count the purchase before paying: paying notifies the UI, which reads the new price.
	var cost := price(item)
	if cost > _wallet.balance:
		return false
	_purchases[item] += 1
	return _wallet.spend(cost)


func damage_multiplier() -> float:
	return 1.0 + 0.2 * _purchases[Item.DAMAGE]
