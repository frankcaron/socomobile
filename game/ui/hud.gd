class_name Hud
extends CanvasLayer
## Displays game state and reports button presses. Holds no rules.

signal purchase_requested(item: Shop.Item)
signal next_wave_requested
signal extract_requested
signal restart_requested

const HIT_MARKER_SECONDS := 0.12
const ANNOUNCEMENT_SECONDS := 2.5

var _shop: Shop
var _shop_buttons := {}
var _hit_marker_left := 0.0
var _announcement_left := 0.0

@onready var _safe: MarginContainer = $Safe
@onready var _health: ProgressBar = $Safe/Layout/Health
@onready var _ammo: Label = $Safe/Layout/Ammo
@onready var _cash: Label = $Safe/Layout/Cash
@onready var _status: Label = $Safe/Layout/Status
@onready var _announcement: Label = $Safe/Layout/Announcement
@onready var _crosshair: Label = $Crosshair
@onready var _shop_panel: PanelContainer = $ShopPanel
@onready var _shop_items: VBoxContainer = $ShopPanel/Rows/Items
@onready var _extract: Button = $ShopPanel/Rows/Extract
@onready var _run_over: PanelContainer = $RunOver
@onready var _run_over_title: Label = $RunOver/Rows/Title
@onready var _summary: Label = $RunOver/Rows/Summary


func _ready() -> void:
	($ShopPanel/Rows/NextWave as Button).pressed.connect(next_wave_requested.emit)
	_extract.pressed.connect(extract_requested.emit)
	($RunOver/Rows/Restart as Button).pressed.connect(restart_requested.emit)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _process(delta: float) -> void:
	_hit_marker_left -= delta
	if _hit_marker_left <= 0.0:
		_crosshair.modulate = Color.WHITE
	_announcement_left -= delta
	_announcement.visible = _announcement_left > 0.0


func setup_shop(shop: Shop) -> void:
	_shop = shop
	for item: Shop.Item in Shop.NAMES:
		var button := Button.new()
		button.custom_minimum_size = Vector2(380, 60)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(purchase_requested.emit.bind(item))
		_shop_items.add_child(button)
		_shop_buttons[item] = button
	refresh_shop()


func refresh_shop() -> void:
	for item: Shop.Item in _shop_buttons:
		var button: Button = _shop_buttons[item]
		button.text = "%s   $%d" % [Shop.NAMES[item], _shop.price(item)]
		button.disabled = not _shop.can_afford(item)


## Offers extraction when there is cash to bank; pass 0 when leaving isn't possible.
func set_shop_open(open: bool, bankable := 0) -> void:
	_shop_panel.visible = open
	_extract.visible = bankable > 0
	_extract.text = "Extract and bank $%d" % bankable


func set_health(current: float, maximum: float) -> void:
	_health.max_value = maximum
	_health.value = current


func set_ammo(magazine: int, reserve: int, reloading: bool) -> void:
	_ammo.text = "RELOADING" if reloading else "%d / %d" % [magazine, reserve]


func set_cash(balance: int) -> void:
	_cash.text = "$%d" % balance


func set_status(text: String) -> void:
	_status.text = text


func announce(text: String) -> void:
	_announcement.text = text
	_announcement_left = ANNOUNCEMENT_SECONDS


func show_hit(headshot: bool) -> void:
	_crosshair.modulate = Color(1.0, 0.8, 0.1) if headshot else Color(1.0, 0.25, 0.2)
	_hit_marker_left = HIT_MARKER_SECONDS


func show_run_over(title: String, summary: String) -> void:
	_shop_panel.hide()
	_crosshair.hide()
	_run_over_title.text = title
	_summary.text = summary
	_run_over.show()


## Keeps the HUD clear of the iPhone's Dynamic Island and home indicator.
func _apply_safe_area() -> void:
	var margins := Vector4(24, 16, 24, 16)
	if OS.has_feature("ios"):
		var window := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var to_canvas := get_viewport().get_visible_rect().size / window
		margins.x = maxf(margins.x, safe.position.x * to_canvas.x)
		margins.y = maxf(margins.y, safe.position.y * to_canvas.y)
		margins.z = maxf(margins.z, (window.x - safe.end.x) * to_canvas.x)
		margins.w = maxf(margins.w, (window.y - safe.end.y) * to_canvas.y)
	_safe.add_theme_constant_override("margin_left", int(margins.x))
	_safe.add_theme_constant_override("margin_top", int(margins.y))
	_safe.add_theme_constant_override("margin_right", int(margins.z))
	_safe.add_theme_constant_override("margin_bottom", int(margins.w))
