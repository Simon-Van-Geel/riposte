## Message en haut de l'écran quand un boss vaincu ouvre un étage. Disparaît seul.
class_name FloorUnlockBanner
extends CanvasLayer


static func show_text(tree: SceneTree, text: String) -> void:
	var banner := FloorUnlockBanner.new()
	banner.name = "FloorUnlockBanner"
	banner.layer = 50
	banner.process_mode = Node.PROCESS_MODE_ALWAYS
	var panel: PanelContainer = banner._build(text)
	tree.current_scene.add_child(banner)

	var tween: Tween = banner.create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.25)
	tween.tween_interval(2.4)
	tween.tween_property(panel, "modulate:a", 0.0, 0.4)
	tween.tween_callback(banner.queue_free)


func _build(text: String) -> PanelContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	center.offset_top = 28.0
	center.offset_bottom = 92.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.13, 0.9)
	style.border_color = Color(0.45, 0.65, 0.95, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.modulate.a = 0.0
	panel.add_theme_stylebox_override(&"panel", style)
	center.add_child(panel)

	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 18)
	label.add_theme_color_override(&"font_color", Color(0.92, 0.95, 1.0, 1.0))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	return panel
