## Autonomous sector boundary trigger displaying a discreet top-screen zone banner
## when the player enters the Area3D volume.
class_name ZoneTrigger
extends Area3D

const FADE_IN_DURATION: float = 0.25
const HOLD_DURATION: float = 1.8
const FADE_OUT_DURATION: float = 0.45
const BANNER_LAYER: int = 15

@export var zone_name: String = "Nom Zone"
@export var accent_color: Color = Color(0.95, 0.92, 0.82)
@export var retrigger_cooldown: float = 12.0

static var _active_banner: CanvasLayer = null
static var _active_tween: Tween = null
static var _last_displayed_zone: String = ""

var _last_trigger_time_msec: int = -1


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not _is_player_body(body):
		return

	if zone_name.strip_edges().is_empty():
		return

	if _last_displayed_zone == zone_name:
		return

	var now_msec: int = Time.get_ticks_msec()
	var cooldown_msec: int = maxi(0, int(retrigger_cooldown * 1000.0))
	if _last_trigger_time_msec >= 0 and (now_msec - _last_trigger_time_msec) < cooldown_msec:
		return

	_last_trigger_time_msec = now_msec
	_last_displayed_zone = zone_name
	_show_banner()


func _is_player_body(body: Node3D) -> bool:
	return body != null and (body.is_in_group(&"player") or body is PlayerController)


func _show_banner() -> void:
	_clear_active_banner()

	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var host_parent: Node = tree.current_scene
	if host_parent == null:
		host_parent = tree.root
	if host_parent == null:
		return

	var banner_layer := CanvasLayer.new()
	banner_layer.name = &"ZoneBannerLayer"
	banner_layer.layer = BANNER_LAYER
	host_parent.add_child(banner_layer)
	_active_banner = banner_layer

	var root_control := Control.new()
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_layer.add_child(root_control)

	var top_center := CenterContainer.new()
	top_center.anchor_left = 0.0
	top_center.anchor_top = 0.0
	top_center.anchor_right = 1.0
	top_center.anchor_bottom = 0.0
	# Sous les barres de l'ennemi sélectionné et du boss.
	top_center.offset_top = 100.0
	top_center.offset_bottom = 168.0
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(top_center)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.modulate.a = 0.0

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.09, 0.12, 0.72)
	panel_style.corner_radius_top_left = 4
	panel_style.corner_radius_top_right = 4
	panel_style.corner_radius_bottom_right = 4
	panel_style.corner_radius_bottom_left = 4
	panel_style.content_margin_left = 24.0
	panel_style.content_margin_right = 24.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override(&"panel", panel_style)
	top_center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override(&"separation", 5)
	panel.add_child(vbox)

	var label := Label.new()
	label.text = zone_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", 20)
	label.add_theme_color_override(&"font_color", Color(0.95, 0.94, 0.90, 1.0))
	vbox.add_child(label)

	var accent_bar := ColorRect.new()
	accent_bar.color = accent_color
	accent_bar.custom_minimum_size = Vector2(140.0, 3.0)
	accent_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(accent_bar)

	var tween: Tween = banner_layer.create_tween()
	_active_tween = tween
	tween.tween_property(panel, "modulate:a", 1.0, FADE_IN_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_interval(HOLD_DURATION)
	tween.tween_property(panel, "modulate:a", 0.0, FADE_OUT_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_banner_finished.bind(banner_layer))


static func _clear_active_banner() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null
	if is_instance_valid(_active_banner):
		_active_banner.queue_free()
	_active_banner = null


static func _on_banner_finished(banner_layer: CanvasLayer) -> void:
	if _active_banner == banner_layer:
		_active_banner = null
		_active_tween = null
	if is_instance_valid(banner_layer):
		banner_layer.queue_free()
