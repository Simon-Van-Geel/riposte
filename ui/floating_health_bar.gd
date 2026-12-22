## Floating 3D health bar.
##
## Attach this script to the FloatingHealth (Node3D) that sits inside the
## enemy scene.  Wire the sibling HealthComponent in the Inspector or let
## _ready() find it automatically on the parent CharacterBody3D.
##
## Expected sub-tree:
##   Enemy (CharacterBody3D)
##   ├── HealthComponent
##   └── FloatingHealth  (Node3D — this script)
##       ├── HealthViewport  (SubViewport)
##       │   └── HealthBar   (ProgressBar)
##       └── HealthSprite    (Sprite3D)
class_name FloatingHealthBar
extends Node3D

# ── Inspector wiring ─────────────────────────────────────
## Leave empty to auto-discover from the parent node.
@export var health_component: HealthComponent

@export var viewport: SubViewport
@export var health_bar: ProgressBar
@export var health_sprite: Sprite3D
@export var health_label: Label


# ── Lifecycle ─────────────────────────────────────────────

func _ready() -> void:
	# ── Auto-resolve node refs from the Inspector path ──────
	# Fallback: find them by type/name in the sub-tree.
	if viewport == null:
		viewport = _find_child_by_name("HealthViewport") as SubViewport
	if health_bar == null and viewport != null:
		health_bar = _find_child_of(viewport, "HealthBar") as ProgressBar
	if health_sprite == null:
		health_sprite = _find_child_by_name("HealthSprite") as Sprite3D
	if health_label == null:
		health_label = _find_label(self)

	# ── Auto-discover HealthComponent on the parent ──────────
	if health_component == null:
		health_component = get_parent().find_child(
				"HealthComponent", true, false) as HealthComponent

	if health_component == null:
		push_error("[FloatingHealthBar] No HealthComponent found on %s" % get_parent().name)
		return

	# ── Bind each SubViewport texture to its own Sprite3D ────
	# This guarantees that every enemy instance renders its own bar,
	# even when multiple enemies share the same packed scene.
	if health_sprite != null and viewport != null:
		health_sprite.texture = viewport.get_texture()
		health_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		health_sprite.no_depth_test = true

	# ── Initialise the ProgressBar with current max HP ───────
	_init_bar(health_component.max_health, health_component.current_health)

	# ── Connect signals ───────────────────────────────────────
	health_component.health_changed.connect(_on_health_changed)
	health_component.died.connect(_on_died)


# ── Helpers ───────────────────────────────────────────────

func _init_bar(max_hp: int, current_hp: int) -> void:
	if health_bar != null:
		health_bar.max_value = max_hp
		health_bar.value     = current_hp
	if health_label != null:
		health_label.text = str(current_hp) + " / " + str(max_hp)
	visible = current_hp > 0 and current_hp < max_hp


func _find_child_by_name(child_name: StringName) -> Node:
	for child in get_children():
		if child.name == child_name:
			return child
	return null


func _find_child_of(parent: Node, child_name: StringName) -> Node:
	if parent == null:
		return null
	for child in parent.get_children():
		if child.name == child_name:
			return child
	return null


func _find_label(node: Node) -> Label:
	if node == null:
		return null
	for child in node.get_children():
		if child is Label:
			return child as Label
		var found := _find_label(child)
		if found != null:
			return found
	return null


# ── Signal callbacks ──────────────────────────────────────

func _on_health_changed(current_hp: int, max_hp: int) -> void:
	if health_bar != null:
		health_bar.max_value = max_hp
		health_bar.value = current_hp
	if health_label != null:
		health_label.text = str(current_hp) + " / " + str(max_hp)
	visible = current_hp > 0 and current_hp < max_hp


func _on_died() -> void:
	hide()
