class_name Hud
extends CanvasLayer
## Displays game state and reports button presses. Holds no rules.

signal restart_requested
## The armory or the end-of-run screen opened or closed.
signal menu_toggled(open: bool)

const HIT_MARKER_SECONDS := 0.12
const ANNOUNCEMENT_SECONDS := 2.5

var controller_in_use := false

var _hit_marker_left := 0.0
var _announcement_left := 0.0

@onready var armory: Armory = $Armory
@onready var _safe: MarginContainer = $Safe
@onready var _health: ProgressBar = $Safe/Layout/Health
@onready var _ammo: Label = $Safe/Layout/Ammo
@onready var _gun_icon: GunIcon = $Safe/Layout/GunIcon
@onready var _cash: Label = $Safe/Layout/Cash
@onready var _status: Label = $Safe/Layout/Status
@onready var _announcement: Label = $Safe/Layout/Announcement
@onready var _crosshair: Label = $Crosshair
@onready var _run_over: PanelContainer = $RunOver
@onready var _run_over_title: Label = $RunOver/Rows/Title
@onready var _restart: Button = $RunOver/Rows/Restart
@onready var _summary: Label = $RunOver/Rows/Summary


func _ready() -> void:
	_restart.pressed.connect(restart_requested.emit)
	Armory.style_button(_restart, true)
	armory.visibility_changed.connect(_on_menu_visibility_changed)
	_run_over.visibility_changed.connect(_on_menu_visibility_changed)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _process(delta: float) -> void:
	_hit_marker_left -= delta
	if _hit_marker_left <= 0.0:
		_crosshair.modulate = Color.WHITE
	_announcement_left -= delta
	_announcement.visible = _announcement_left > 0.0


## Hides the touch buttons and highlights something for the D-pad to move from.
func use_controller() -> void:
	controller_in_use = true
	get_tree().call_group(TouchControls.GROUP, "hide")
	_focus_menu()


func stop_using_controller() -> void:
	controller_in_use = false
	get_tree().call_group(TouchControls.GROUP, "show")


func _focus_menu() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused and focused.is_visible_in_tree() and focused.has_focus(true):
		return
	if _run_over.visible:
		_restart.grab_focus()
	elif armory.visible:
		armory.focus_selected_gun()


func _on_menu_visibility_changed() -> void:
	menu_toggled.emit(armory.visible or _run_over.visible)
	if controller_in_use:
		_focus_menu()


func set_health(current: float, maximum: float) -> void:
	_health.max_value = maximum
	_health.value = current


func set_weapon(weapon: WeaponState, levels: Dictionary) -> void:
	_gun_icon.show_gun(weapon.stats, levels)


func set_ammo(weapon: WeaponState) -> void:
	if weapon.is_reloading():
		_ammo.text = "RELOADING"
	elif weapon.stats.infinite_reserve:
		_ammo.text = "%d / ∞" % weapon.magazine
	else:
		_ammo.text = "%d / %d" % [weapon.magazine, weapon.reserve]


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
	armory.hide()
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
