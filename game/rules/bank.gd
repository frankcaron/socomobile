class_name Bank
## Cash saved between runs. A run carries all of it in: extract to keep what you hold, die to lose it.

const DEFAULT_PATH := "user://bank.cfg"

## Tests point this elsewhere so they never touch a real save.
static var path := DEFAULT_PATH


static func load_balance() -> int:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return 0
	return maxi(int(file.get_value("bank", "balance", 0)), 0)


static func save_balance(balance: int) -> void:
	var file := ConfigFile.new()
	file.set_value("bank", "balance", balance)
	var error := file.save(path)
	if error != OK:
		push_error("Could not save the bank: %s" % error_string(error))
