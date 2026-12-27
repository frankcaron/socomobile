class_name Armory
extends PanelContainer
## The between-wave shop: pick a gun, buy it, upgrade it. Shows state and reports presses; no rules.

signal gun_requested(stats: WeaponStats)
signal equip_requested(stats: WeaponStats)
signal upgrade_requested(stats: WeaponStats, track: Upgrades.Track)
signal item_requested(item: Shop.Item)
signal next_wave_requested
signal extract_requested

const GOLD := Color(0.95, 0.75, 0.3)
const DIM := Color(1, 1, 1, 0.6)
const TURN_SPEED := 0.6

## False until the first time it opens, when there is nothing to come back to.
var has_opened := false

var _wallet: Wallet
var _shop: Shop
var _loadout: Loadout
var _selected: WeaponStats = WeaponCatalog.ALL[0]
var _can_extract := false
var _model: GunModel

## Gun id -> card parts.
var _cards := {}
var _item_buttons := {}
var _upgrade_buttons := {}
var _stat_bars := {}

@onready var _title: Label = $Rows/Header/Title
@onready var _cash: Label = $Rows/Header/Cash
@onready var _guns: GridContainer = $Rows/Main/Guns
@onready var _viewport: SubViewport = $Rows/Main/Detail/Preview/Viewport
@onready var _turntable: Node3D = $Rows/Main/Detail/Preview/Viewport/Turntable
@onready var _preview_camera: Camera3D = $Rows/Main/Detail/Preview/Viewport/Camera
@onready var _gun_name: Label = $Rows/Main/Detail/GunName
@onready var _gun_blurb: Label = $Rows/Main/Detail/GunBlurb
@onready var _stats: GridContainer = $Rows/Main/Detail/Stats
@onready var _upgrades: GridContainer = $Rows/Main/Detail/Upgrades
@onready var _buy: Button = $Rows/Main/Detail/Buy
@onready var _footer: HBoxContainer = $Rows/Footer
@onready var _extract: Button = $Rows/Footer/Extract


func _ready() -> void:
	hide()
	for stats in WeaponCatalog.ALL:
		_add_card(stats)
	for stat: String in ["Damage", "Fire rate", "Accuracy", "Control"]:
		_add_stat_bar(stat)
	for track: Upgrades.Track in Upgrades.NAMES:
		var button := _make_button(Vector2(0, 56))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: upgrade_requested.emit(_selected, track))
		_upgrades.add_child(button)
		_upgrade_buttons[track] = button
	for item: Shop.Item in Shop.NAMES:
		var button := _make_button(Vector2(210, 60))
		button.text = "%s   $%d" % [Shop.NAMES[item], Shop.PRICES[item]]
		button.pressed.connect(item_requested.emit.bind(item))
		_footer.add_child(button)
		_footer.move_child(button, item)
		_item_buttons[item] = button
	var next_wave: Button = $Rows/Footer/NextWave
	style_button(_buy, true)
	style_button(_extract)
	style_button(next_wave, true)
	_buy.pressed.connect(_on_buy_pressed)
	next_wave.pressed.connect(next_wave_requested.emit)
	_extract.pressed.connect(extract_requested.emit)


func _process(delta: float) -> void:
	if visible:
		_turntable.rotate_y(TURN_SPEED * delta)


func setup(wallet: Wallet, shop: Shop, loadout: Loadout) -> void:
	_wallet = wallet
	_shop = shop
	_loadout = loadout
	_wallet.changed.connect(func(_balance: int) -> void: refresh())
	_loadout.changed.connect(refresh)


func open(title: String, can_extract: bool) -> void:
	_title.text = title
	_can_extract = can_extract
	has_opened = true
	select(WeaponCatalog.find(_loadout.primary if _loadout.primary else WeaponCatalog.SIDEARM))
	show()


func focus_selected_gun() -> void:
	_cards[_selected.id].button.grab_focus()


func select(stats: WeaponStats) -> void:
	_selected = stats
	# Start three-quarters on, which shows the most of the gun.
	_turntable.rotation.y = deg_to_rad(-65.0)
	refresh()


func refresh() -> void:
	_cash.text = "$%d" % _wallet.balance
	_extract.visible = _can_extract
	_extract.text = "Extract with $%d" % _wallet.balance
	for item: Shop.Item in _item_buttons:
		_item_buttons[item].disabled = not _shop.can_afford(Shop.PRICES[item])
	for stats in WeaponCatalog.ALL:
		_refresh_card(stats)
	_refresh_detail()
	_link_focus()


## Fixes the D-pad routes that Godot guesses wrong, such as never reaching Extract.
func _link_focus() -> void:
	# From the detail column, left returns to the gun being shown.
	var card: Button = _cards[_selected.id].button
	for button: Button in [_buy, _upgrade_buttons[Upgrades.Track.BARREL], _upgrade_buttons[Upgrades.Track.GRIP]]:
		button.focus_neighbor_left = button.get_path_to(card)
	# The bottom row runs left to right.
	var row: Array[Button] = []
	for child in _footer.get_children():
		if child is Button and child.visible:
			row.append(child)
	for i in row.size() - 1:
		row[i].focus_neighbor_right = row[i].get_path_to(row[i + 1])
		row[i + 1].focus_neighbor_left = row[i + 1].get_path_to(row[i])


func _refresh_card(stats: WeaponStats) -> void:
	var card: Dictionary = _cards[stats.id]
	card.icon.show_gun(stats, _loadout.levels(stats.id))
	card.button.set_pressed_no_signal(stats == _selected)
	var status := "$%d" % stats.price
	var tint := GOLD if _shop.can_afford(stats.price) else DIM
	if stats.id == _loadout.primary or stats.id == WeaponCatalog.SIDEARM:
		status = "CARRIED"
		tint = Color(0.55, 0.9, 0.55)
	elif _loadout.owns(stats.id):
		status = "OWNED"
		tint = Color.WHITE
	card.status.text = status
	card.status.modulate = tint


func _refresh_detail() -> void:
	var owned := _loadout.owns(_selected.id)
	var levels := _loadout.levels(_selected.id)
	var fitted := Upgrades.apply(_selected, levels)
	_gun_name.text = "%s   %s" % [_selected.display_name, _selected.category]
	_gun_blurb.text = _selected.blurb
	_show_model(levels)

	# Bars compare guns with each other; full means best in class, not a maximum.
	_stat_bars["Damage"].value = clampf(fitted.damage * sqrt(fitted.pellets) / 120.0, 0.0, 1.0)
	_stat_bars["Fire rate"].value = fitted.shots_per_second() / 13.0
	_stat_bars["Accuracy"].value = 1.0 / (1.0 + fitted.aim_spread_degrees * 1.5)
	_stat_bars["Control"].value = 1.0 - clampf(_mean_kick(fitted) / 1.6, 0.0, 0.95)

	for track: Upgrades.Track in _upgrade_buttons:
		var button: Button = _upgrade_buttons[track]
		var level := _loadout.level(_selected.id, track)
		var cost := _shop.upgrade_price(_selected, track)
		var heading: String = Upgrades.NAMES[track]
		if Upgrades.MAX_LEVEL[track] > 1:
			heading += " %d/%d" % [level, Upgrades.MAX_LEVEL[track]]
		button.text = "%s   %s\n%s" % [
			heading, "FITTED" if cost == Shop.MAXED else "$%d" % cost, Upgrades.EFFECTS[track]
		]
		button.disabled = not owned or cost == Shop.MAXED or not _shop.can_afford(cost)

	var carried := _selected.id == _loadout.primary or _selected.id == WeaponCatalog.SIDEARM
	if not owned:
		_buy.text = "Buy %s   $%d" % [_selected.display_name, _selected.price]
	else:
		_buy.text = "Carried" if carried else "Carry this gun"
	_buy.disabled = carried or (not owned and not _shop.can_afford(_selected.price))


static func _mean_kick(stats: WeaponStats) -> float:
	var total := 0.0
	for kick in stats.recoil_pattern:
		total += kick.length()
	return total / stats.recoil_pattern.size() * stats.recoil_scale


func _show_model(levels: Dictionary) -> void:
	if _model:
		_model.queue_free()
	_model = _selected.model.instantiate()
	_model.fit(levels)
	_turntable.add_child(_model)
	# Spin around the middle of the gun, and zoom so each gun fills the view.
	var bounds := _model.profile()
	var center := bounds.get_center()
	_model.position = Vector3(0, -center.y, center.x)
	var aspect := float(_viewport.size.x) / _viewport.size.y
	_preview_camera.size = maxf(bounds.size.y * 1.2, bounds.size.x * 1.1 / aspect)


## With a controller, A on a gun jumps to its buy button. A tap or click only selects it.
func _on_card_pressed(stats: WeaponStats) -> void:
	select(stats)
	if _cards[stats.id].button.has_focus(true):
		_first_enabled_action().grab_focus()


func _first_enabled_action() -> Button:
	for button: Button in [_buy] + _upgrade_buttons.values():
		if not button.disabled:
			return button
	return _buy


func _on_buy_pressed() -> void:
	if _loadout.owns(_selected.id):
		equip_requested.emit(_selected)
	else:
		gun_requested.emit(_selected)


func _add_card(stats: WeaponStats) -> void:
	var button := _make_button(Vector2(250, 146))
	button.toggle_mode = true
	button.pressed.connect(_on_card_pressed.bind(stats))
	# Moving the highlight with a D-pad previews each gun.
	button.focus_entered.connect(select.bind(stats))
	_guns.add_child(button)

	var icon := GunIcon.new()
	button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	icon.offset_bottom = -32
	var title := _make_label(stats.display_name, 18)
	button.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 8)
	var status := _make_label("", 18)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
	status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_cards[stats.id] = { "button": button, "icon": icon, "status": status }


func _add_stat_bar(stat: String) -> void:
	_stats.add_child(_make_label(stat, 16))
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	bar.add_theme_stylebox_override("fill", fill)
	_stats.add_child(bar)
	_stat_bars[stat] = bar


static func _make_button(minimum: Vector2) -> Button:
	var button := Button.new()
	button.custom_minimum_size = minimum
	style_button(button)
	return button


static func style_button(button: Button, accent := false) -> void:
	var fills := {
		"normal": Color(0.62, 0.46, 0.14) if accent else Color(0.19, 0.21, 0.22),
		"pressed": Color(0.33, 0.31, 0.24),
		"disabled": Color(0.12, 0.13, 0.135),
	}
	for state: String in fills:
		var box := StyleBoxFlat.new()
		box.bg_color = fills[state]
		box.set_corner_radius_all(5)
		box.set_content_margin_all(6)
		if state == "pressed":
			box.set_border_width_all(2)
			box.border_color = GOLD
		button.add_theme_stylebox_override(state, box)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.border_color = Color.WHITE
	focus.set_corner_radius_all(5)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("hover", button.get_theme_stylebox("normal"))


static func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	return label
