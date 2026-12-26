class_name Bank
## Cash and guns saved between runs. A run carries all of it in: extract to keep it, die to lose it.

const DEFAULT_PATH := "user://bank.cfg"

## Tests point this elsewhere so they never touch a real save.
static var path := DEFAULT_PATH


static func load_balance() -> int:
	return maxi(int(_open().get_value("bank", "balance", 0)), 0)


static func load_loadout() -> Loadout:
	return Loadout.from_data(_open().get_value("bank", "loadout", {}))


static func save(balance: int, loadout: Loadout) -> void:
	var file := ConfigFile.new()
	file.set_value("bank", "balance", balance)
	file.set_value("bank", "loadout", loadout.to_data())
	var error := file.save(path)
	if error != OK:
		push_error("Could not save the bank: %s" % error_string(error))


static func clear() -> void:
	save(0, Loadout.new())


static func _open() -> ConfigFile:
	var file := ConfigFile.new()
	file.load(path)
	return file
