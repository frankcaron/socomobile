class_name Wallet
extends RefCounted
## Cash earned during a run.

signal changed(balance: int)

var balance: int = 0


func earn(amount: int) -> void:
	assert(amount >= 0)
	balance += amount
	changed.emit(balance)


## Returns false and takes nothing when the balance is too low.
func spend(amount: int) -> bool:
	assert(amount >= 0)
	if amount > balance:
		return false
	balance -= amount
	changed.emit(balance)
	return true
