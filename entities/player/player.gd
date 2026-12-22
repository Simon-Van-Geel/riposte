class_name PlayerController
extends CharacterBody3D
## Déplacement point-and-click + ciblage / attaque de base (Godot 4.3+).
##
## États :
##   IDLE      : à l'arrêt
##   MOVING    : déplacement libre vers un point du sol (plan Y = ground_height)
##   CHASING   : poursuite d'une cible ennemie via le NavMesh
##   ATTACKING : à portée de la cible, frappe à chaque fin de cooldown
##
## Scène attendue :
##   Player (CharacterBody3D, ce script)
##   ├── CollisionShape3D (capsule)
##   ├── NavigationAgent3D   (utilisé pour récupérer la carte de navigation)
##   ├── Camera3D
##   └── VisualRoot (Node3D, optionnel : meshes/modèle à faire pivoter)
##
## Un ennemi = un corps physique sur le Layer 3 qui possède un enfant
## HealthComponent (sur le corps touché par le rayon, ou sur son parent).
##
## IMPORTANT : ne fais jamais pivoter le nœud racine si la Camera3D est son
## enfant. On pivote `visual_root`.

signal destination_reached
signal destination_set(position: Vector3)
signal attacked(target: Node3D)
signal skill_used(slot_index: int, cooldown: float)
signal dodge_cooldown_updated(remaining: float, total: float)

enum State { IDLE, MOVING, CHASING, ATTACKING, DASHING, DODGING }

const DASH_DURATION: float = 0.15
## Écart toléré entre la place voulue derrière un ennemi et le sol navigable.
const SHADOW_STEP_SNAP: float = 0.3
## Places essayées autour de l'ennemi, en degrés depuis son dos.
const SHADOW_STEP_ANGLES: Array[float] = [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]
const SKILL_VFX_DURATION: float = 0.25
const HIT_FLASH_DURATION: float = 0.12
## Distingue les dégâts reçus des dégâts infligés.
const DAMAGE_TAKEN_COLOR: Color = Color("#ff5a4d")
const LEVEL_UP_COLOR: Color = Color("#ffd65c")
const SKILL_PROJECTILE_SCENE: PackedScene = preload("res://combat/skill_projectile.tscn")
const FLOATING_DAMAGE_SCENE: PackedScene = preload("res://combat/floating_damage.tscn")

@export_group("Movement")
@export var move_speed: float = 6.0
@export var turn_speed: float = 14.0
## Distance horizontale (m) sous laquelle on considère être arrivé (point libre).
@export var stop_distance: float = 0.15
## Distance horizontale (m) pour valider un point intermédiaire du chemin.
@export var waypoint_tolerance: float = 0.3
@export var max_fall_speed: float = 40.0

@export_group("Click")
## Hauteur du plan virtuel (niveau du sol).
@export var ground_height: float = 0.0
## Si le point cliqué est trop loin de tout point navigable, le clic est ignoré.
@export var max_snap_distance: float = 4.0
## Calques physiques des ennemis (Layer 3 = valeur 4).
@export_flags_3d_physics var enemy_mask: int = 4
@export var pick_ray_length: float = 200.0

@export_group("Combat")
## Distance horizontale (centre à centre) à laquelle on frappe.
## Doit être > rayon de ta capsule + rayon de la cible si elles se collisionnent.
@export var attack_range: float = 1.5
## Marge avant de reprendre la poursuite si la cible s'éloigne (évite le yo-yo).
@export var attack_range_leeway: float = 0.3
## Portée supplémentaire à l'impact, pour une cible qui recule pendant l'élan.
@export var hit_range_tolerance: float = 0.5
## Fréquence de recalcul du chemin pendant la poursuite (cible mobile).
@export var repath_interval: float = 0.25

## Coups enchaînés automatiquement, dans l'ordre.
@export var attack_steps: Array[AttackStep] = []
## Temps laissé après le délai d'un coup avant de repartir du premier.
@export var combo_grace_time: float = 0.6

@export_group("Combat Feel")
@export var melee_knockback_force: float = 6.0
@export var skill_knockback_force: float = 8.5
## Un ennemi à cette distance du curseur compte comme visé par une compétence.
@export var skill_aim_radius: float = 1.5
## Geste du Pas de l'ombre, joué à partir de l'impact.
@export var shadow_step_attack: AttackStep
## Temps avant le coup suivant, en part du délai de l'arme : laisse voir le geste.
@export var shadow_step_recovery: float = 0.5
@export var skill_hit_shake: float = 0.40
@export var skill_hitstop_duration: float = 0.055
@export var player_hurt_shake: float = 0.35

@export_group("Anti-blocage")
@export var stuck_timeout: float = 0.35
@export_range(0.01, 0.5) var stuck_speed_ratio: float = 0.1

@export_group("Références")
@export var visual_root: Node3D

@export_group("Animations")
@export var anim_idle: String = "Idle_A"
@export var anim_move: String = "Running_A"
## Joué quand le joueur est blessé à l'arrêt : ne coupe ni attaque, ni course, ni esquive.
@export var anim_hurt: StringName = &""
@export var anim_death: StringName = &""
@export var anim_blend_time: float = 0.15
## Fondu court des coups et de l'esquive : l'élan doit rester visible.
@export var attack_blend_time: float = 0.05

@export_group("Input Buffering")
@export var attack_buffer_time: float = 0.18
@export var dodge_buffer_time: float = 0.15

@export_group("Dodge")
@export var dodge_speed: float = 13.0
@export var dodge_duration: float = 0.26
@export var dodge_invuln_duration: float = 0.22
@export var dodge_cooldown: float = 0.95
@export var anim_dodge: StringName = &""

@export_group("Debug")
@export var debug_log: bool = false
## SP basculée par la touche T pour les tests.
@export var test_sp_id: String = "sp_guerrier"

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var weapon_manager: WeaponManager = $WeaponManager
@onready var camera: Camera3D = $Camera3D
@onready var health_component: HealthComponent = $HealthComponent
@onready var held_sword: HeldSword = $HeldSword


var is_moving: bool:
	get:
		return _state == State.MOVING or _state == State.CHASING

var current_target: Node3D:
	get:
		return _target if is_instance_valid(_target) else null

var _state: State = State.IDLE
var _nav_ready: bool = false
var _path: PackedVector3Array = PackedVector3Array()
var _path_index: int = 0
var _stuck_timer: float = 0.0
var _ground_plane: Plane

var _target: Node3D
var _target_health: HealthComponent
var _repath_timer: float = 0.0

# Le clic est mémorisé puis traité dans _physics_process : l'accès à
# direct_space_state (raycast) y est toujours sûr.
var _has_pending_click: bool = false
var _pending_click_pos: Vector2 = Vector2.ZERO
var anim_player: AnimationPlayer = null
var _is_playing_action_anim: bool = false
var _mesh_instances: Array[MeshInstance3D] = []
var _original_materials: Array[Material] = []
var _flash_material: StandardMaterial3D
var _flash_tween: Tween = null
## skill_id (String) -> cooldown remaining (float)
var _skill_cooldowns: Dictionary = {}
var _dash_time_left: float = 0.0
var _dash_velocity: Vector3 = Vector3.ZERO
var _dash_damage: int = 0
var _dash_hit_radius: float = 1.6
var _dash_direction: Vector3 = Vector3.FORWARD
var _dash_hit_targets: Array[HealthComponent] = []
var _attack_sequence_id: int = 0
var _combo: ComboTracker = null
var _is_attack_in_progress: bool = false
var _attack_buffer_timer: float = 0.0
var _buffered_attack_target: Node3D = null
var _buffered_attack_health: HealthComponent = null
var _dodge_buffer_timer: float = 0.0
var _dodge_time_left: float = 0.0
var _dodge_invuln_left: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_cooldown_total: float = 0.0
var _dodge_direction: Vector3 = Vector3.FORWARD
var _is_invulnerable: bool = false
var _visual_root_base_rotation_x: float = 0.0
var _visual_root_base_rotation_z: float = 0.0
var _has_dodge_tilt: bool = false
var _dodge_played_anim: bool = false


func _ready() -> void:
	add_to_group(&"player")
	_ground_plane = Plane(Vector3.UP, ground_height)

	if visual_root == null:
		visual_root = get_node_or_null("VisualRoot") as Node3D
	_cache_visual_nodes()

	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color(1.0, 0.45, 0.45, 1.0)

	if health_component == null:
		health_component = find_child("HealthComponent", true, false) as HealthComponent
	if health_component != null:
		health_component.damage_taken.connect(_on_player_damage_taken)
		health_component.is_invulnerable = _is_invulnerable

	_ensure_dodge_input_action()

	_combo = ComboTracker.new(attack_steps.size(), combo_grace_time)
	weapon_manager.weapon_changed.connect(_on_weapon_changed)
	_on_weapon_changed(weapon_manager.current_weapon)

	SPManager.sp_activated.connect(_on_sp_activated)
	SPManager.sp_deactivated.connect(_on_sp_deactivated)
	PlayerState.player_died.connect(_on_player_died)
	PlayerState.leveled_up.connect(_on_leveled_up)
	if SPManager.active_sp != null:
		_apply_sp_visual(SPManager.active_sp)

	# La NavigationServer n'est synchronisée qu'après la 1re frame physique.
	await get_tree().physics_frame
	_nav_ready = true


func _unhandled_input(event: InputEvent) -> void:
	if PlayerState.is_dead or get_tree().paused or (health_component != null and health_component.current_health <= 0):
		return

	if event.is_action_pressed(&"dodge", false):
		if _can_start_dodge():
			_start_dodge()
		else:
			_dodge_buffer_timer = dodge_buffer_time
		return

	if InputMap.has_action(&"attack") and event.is_action_pressed(&"attack", false):
		_attack_buffer_timer = attack_buffer_time
		return

	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo:
		if key_event.keycode == KEY_T or key_event.physical_keycode == KEY_T:
			SPManager.toggle_selected_sp()
			return
		if key_event.keycode == KEY_R or key_event.physical_keycode == KEY_R:
			SPManager.cycle_selected_sp()
			return
		if _is_slot_key(key_event, KEY_1, KEY_KP_1):
			_try_use_skill(0)
			return
		if _is_slot_key(key_event, KEY_2, KEY_KP_2):
			_try_use_skill(1)
			return
		if _is_slot_key(key_event, KEY_3, KEY_KP_3):
			PlayerState.use_potion()
			return

	if event is InputEventMouseButton \
			and event.pressed \
			and (event.button_index == MOUSE_BUTTON_LEFT \
				or event.button_index == MOUSE_BUTTON_RIGHT):
		_has_pending_click = true
		_pending_click_pos = event.position


func _physics_process(delta: float) -> void:
	for skill_id_variant: Variant in _skill_cooldowns.keys():
		var skill_id: String = skill_id_variant as String
		var remaining: float = (_skill_cooldowns[skill_id] as float) - delta
		if remaining > 0.0:
			_skill_cooldowns[skill_id] = remaining
		else:
			_skill_cooldowns.erase(skill_id)

	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)
		dodge_cooldown_updated.emit(_dodge_cooldown_timer, _dodge_cooldown_total)

	if _dodge_invuln_left > 0.0:
		_dodge_invuln_left = maxf(0.0, _dodge_invuln_left - delta)
		if _dodge_invuln_left <= 0.0:
			_set_invulnerable(false)

	if _dodge_buffer_timer > 0.0:
		_dodge_buffer_timer = maxf(0.0, _dodge_buffer_timer - delta)

	if _attack_buffer_timer > 0.0:
		_attack_buffer_timer = maxf(0.0, _attack_buffer_timer - delta)
		if _attack_buffer_timer <= 0.0:
			_buffered_attack_target = null
			_buffered_attack_health = null

	_combo.tick(delta)

	if PlayerState.is_dead:
		_has_pending_click = false
		_attack_buffer_timer = 0.0
		_dodge_buffer_timer = 0.0
		_buffered_attack_target = null
		_buffered_attack_health = null
		_set_invulnerable(false)
		_apply_gravity(delta)
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if _state == State.DASHING or _state == State.DODGING:
		if _has_pending_click:
			_has_pending_click = false
			_buffer_attack_from_click(_pending_click_pos)
	elif _has_pending_click:
		_has_pending_click = false
		_process_click(_pending_click_pos)

	if _dodge_buffer_timer > 0.0 and _can_start_dodge():
		_dodge_buffer_timer = 0.0
		_start_dodge()

	if _attack_buffer_timer > 0.0 and _can_execute_buffered_attack():
		_consume_buffered_attack()

	_apply_gravity(delta)

	match _state:
		State.MOVING:
			_update_moving(delta)
		State.CHASING:
			_update_chase(delta)
		State.ATTACKING:
			_update_attack(delta)
		State.DASHING:
			_update_dash(delta)
		State.DODGING:
			_update_dodge(delta)

	move_and_slide()

	if _state == State.MOVING or _state == State.CHASING:
		_check_stuck(delta)

	# Repartir après un coup coupe la fin du geste, sinon le joueur glisse.
	if _state == State.MOVING or (_state == State.CHASING and not _is_attack_in_progress):
		_is_playing_action_anim = false

	if not _is_playing_action_anim:
		var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
		if horizontal_speed > 0.2:
			play_anim(anim_move)
		else:
			play_anim(anim_idle)


# --------------------------------------------------------------------------
# Clic : ennemi d'abord, sinon sol
# --------------------------------------------------------------------------
func _process_click(screen_pos: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_log("ÉCHEC : aucune Camera3D 'current' dans le viewport")
		return

	# 1. Raycast physique, uniquement sur le calque des ennemis.
	var health := _pick_enemy(cam, screen_pos)
	if health != null:
		var body := health.get_parent() as Node3D
		if body != null:
			_set_target(body, health)
			return

	# 2. Aucun ennemi : intersection avec le plan du sol (annule le ciblage).
	var ray_origin := cam.project_ray_origin(screen_pos)
	var ray_dir := cam.project_ray_normal(screen_pos)
	var hit: Variant = _ground_plane.intersects_ray(ray_origin, ray_dir)
	if hit == null:
		_log("ÉCHEC : le rayon ne coupe pas le plan Y=%s" % ground_height)
		return

	move_to(hit)


func _pick_enemy(cam: Camera3D, screen_pos: Vector2) -> HealthComponent:
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * pick_ray_length
	var query := PhysicsRayQueryParameters3D.create(from, to, enemy_mask)
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return null

	var collider := result["collider"] as Node
	if collider == null:
		return null

	var health := _find_health_component(collider)
	if health == null or health.current_health <= 0:
		return null  # pas d'HP, ou cible déjà morte : on traite comme un clic sol
	return health


func _find_health_component(node: Node) -> HealthComponent:
	# On cherche sur le corps touché, puis sur son parent (cas d'une hitbox enfant).
	for candidate in [node, node.get_parent()]:
		if candidate == null:
			continue
		for child in candidate.get_children():
			if child is HealthComponent:
				return child as HealthComponent
	return null


# --------------------------------------------------------------------------
# API publique
# --------------------------------------------------------------------------
## Déplacement libre vers un point du monde (annule le ciblage en cours).
func move_to(world_point: Vector3) -> void:
	if not _nav_ready:
		return

	_cancel_target()

	var path := _compute_path(world_point, true)
	if path.is_empty():
		return

	_path = path
	_path_index = 1  # le point 0 est la position de départ
	_stuck_timer = 0.0
	_state = State.MOVING
	_log("Déplacement libre : %d points" % path.size())
	destination_set.emit(path[path.size() - 1])


func stop() -> void:
	_cancel_attack()
	_cancel_dodge()
	_cancel_target()
	_go_idle()


func is_invulnerable() -> bool:
	return _is_invulnerable or (health_component != null and health_component.is_invulnerable)


func get_dodge_action_label() -> String:
	_ensure_dodge_input_action()
	for ev: InputEvent in InputMap.action_get_events(&"dodge"):
		var key_ev := ev as InputEventKey
		if key_ev == null:
			continue
		var keycode: Key = key_ev.keycode if key_ev.keycode != KEY_NONE else key_ev.physical_keycode
		match keycode:
			KEY_SHIFT:
				return "Shift"
			KEY_SPACE:
				return "Espace"
			KEY_CTRL:
				return "Ctrl"
			KEY_ALT:
				return "Alt"
			_:
				var label: String = OS.get_keycode_string(keycode)
				if not label.is_empty():
					return label
	return "Espace"


# --------------------------------------------------------------------------
# Ciblage
# --------------------------------------------------------------------------
func _set_target(body: Node3D, health: HealthComponent) -> void:
	if not _nav_ready:
		return

	# Re-clic sur la cible déjà verrouillée : bufferise la prochaine attaque si occupé.
	if health == _target_health \
			and (_state == State.CHASING or _state == State.ATTACKING):
		if _state == State.ATTACKING and (_is_attack_in_progress or not weapon_manager.can_attack):
			_arm_attack_buffer(body, health)
		return

	if _is_attack_in_progress or not weapon_manager.can_attack:
		_arm_attack_buffer(body, health)

	_clear_target()
	_target = body
	_target_health = health
	health.died.connect(_on_target_died)
	_stuck_timer = 0.0
	_log("Cible verrouillée : %s" % body.name)

	if _flat_distance_to(body.global_position) <= attack_range:
		_enter_attack()
	else:
		_state = State.CHASING
		_repath_timer = 0.0  # chemin calculé dès la prochaine mise à jour


func _clear_target() -> void:
	if is_instance_valid(_target_health) \
			and _target_health.died.is_connected(_on_target_died):
		_target_health.died.disconnect(_on_target_died)
	_target = null
	_target_health = null


## Annule le ciblage ; si on poursuivait / attaquait, on s'arrête.
func _cancel_target() -> void:
	_clear_target()
	if _state == State.CHASING or _state == State.ATTACKING:
		_go_idle()


func _is_target_valid() -> bool:
	return is_instance_valid(_target) \
		and is_instance_valid(_target_health) \
		and _target_health.current_health > 0


func _on_target_died() -> void:
	_log("Cible morte")
	_cancel_target()


# --------------------------------------------------------------------------
# États
# --------------------------------------------------------------------------
func _update_moving(delta: float) -> void:
	if _follow_path(delta):
		_go_idle()
		destination_reached.emit()


func _update_chase(delta: float) -> void:
	if not _is_target_valid():
		_cancel_target()
		return

	if _is_attack_in_progress:
		_hold_position()
		return

	# À portée : on arrête de courir et on frappe.
	if _flat_distance_to(_target.global_position) <= attack_range:
		_enter_attack()
		return

	_repath_timer -= delta
	if _repath_timer <= 0.0 and not _repath_to_target():
		_log("Cible inatteignable : ciblage annulé")
		_cancel_target()
		return

	# Fin de chemin atteinte mais toujours hors de portée (cible qui a bougé).
	if _follow_path(delta) and not _repath_to_target():
		_log("Cible inatteignable : ciblage annulé")
		_cancel_target()


func _update_attack(delta: float) -> void:
	if not _is_target_valid():
		_cancel_target()
		return

	var to_target := _target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()

	# La cible s'est éloignée au-delà de la marge : on reprend la poursuite.
	if not _is_attack_in_progress and dist > attack_range + attack_range_leeway:
		_state = State.CHASING
		_repath_timer = 0.0
		return

	_hold_position()
	if dist > 0.001:
		_face_direction(to_target / dist, delta)

	if weapon_manager.can_attack and not _is_attack_in_progress:
		_perform_attack()


## Reste sur place pendant l'élan, sinon le joueur glisse en position d'attaque.
func _hold_position() -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_stuck_timer = 0.0


func _enter_attack() -> void:
	_state = State.ATTACKING
	_path = PackedVector3Array()
	_stuck_timer = 0.0
	velocity.x = 0.0
	velocity.z = 0.0
	_log("À portée : attaque")


func _perform_attack() -> void:
	_attack_sequence_id += 1
	var seq_id: int = _attack_sequence_id
	_is_attack_in_progress = true
	# Le coup vise l'ennemi de départ, même si le joueur en choisit un autre pendant l'élan.
	var target: Node3D = _target
	var target_health: HealthComponent = _target_health
	var step: AttackStep = _next_attack_step()
	var attack_speed: float = weapon_manager.get_current_attack_speed()
	weapon_manager.start_cooldown(step.interval_mult)
	AudioManager.play_sfx("swing")

	var hit_delay: float = 0.0
	if anim_player != null and is_instance_valid(anim_player) \
			and not step.animation.is_empty() and anim_player.has_animation(step.animation):
		_is_playing_action_anim = true
		play_anim(step.animation, true, step.get_anim_speed(attack_speed), attack_blend_time)
		hit_delay = step.get_hit_delay(attack_speed)

	if hit_delay > 0.0:
		await get_tree().create_timer(hit_delay, false).timeout
		if seq_id != _attack_sequence_id or not is_inside_tree() or PlayerState.is_dead:
			return

	# Références libérées pendant l'élan : à écarter avant de les passer en paramètres typés.
	if is_instance_valid(target) and is_instance_valid(target_health):
		_execute_attack_hit(step, target, target_health)
	else:
		_combo.cancel_hit(weapon_manager.get_cooldown_remaining())
	if seq_id == _attack_sequence_id:
		_is_attack_in_progress = false


## Coup suivant de l'enchaînement ; un coup simple si aucun n'est configuré.
func _next_attack_step() -> AttackStep:
	var index: int = _combo.begin_hit()
	return attack_steps[index] if index < attack_steps.size() else AttackStep.new()


func _cancel_attack() -> void:
	_attack_sequence_id += 1
	_is_attack_in_progress = false
	_combo.cancel_hit(weapon_manager.get_cooldown_remaining())
	if not _dodge_played_anim:
		_is_playing_action_anim = false


func _execute_attack_hit(step: AttackStep, target: Node3D, target_health: HealthComponent) -> void:
	var time_until_next: float = weapon_manager.get_cooldown_remaining()
	if PlayerState.is_dead or _state == State.DODGING or _state == State.DASHING \
			or (health_component != null and health_component.current_health <= 0) \
			or not _is_target_valid() or target_health.current_health <= 0 \
			or _flat_distance_to(target.global_position) > attack_range + attack_range_leeway + hit_range_tolerance:
		_combo.cancel_hit(time_until_next)
		return
	# Avant les dégâts : la mort de la cible annule l'attaque en cours.
	_combo.land_hit(time_until_next)
	var hit_pos: Vector3 = target.global_position + Vector3(0.0, 1.0, 0.0)
	var damage: int = roundi(weapon_manager.get_melee_damage() * step.damage_mult)
	_log("Coup sur %s (%d dégâts)" % [target.name, damage])
	attacked.emit(target)  # point d'accroche pour animation / sons / VFX
	HitVFX.spawn(get_tree().current_scene, hit_pos, Color(1.0, 0.92, 0.6), 1.0)
	if step.is_heavy and target.has_method("mark_next_hit_heavy"):
		target.mark_next_hit_heavy()
	# Peut émettre `died` -> _on_target_died() nettoie la cible.
	target_health.take_damage(damage, self)
	if is_instance_valid(target) and target.has_method("apply_knockback"):
		var dir: Vector3 = target.global_position - global_position
		dir.y = 0.0
		target.apply_knockback(dir, melee_knockback_force * step.knockback_mult)
	CombatJuice.shake(step.shake)
	CombatJuice.hitstop(step.hitstop)


func _go_idle() -> void:
	_state = State.IDLE
	_stuck_timer = 0.0
	_path = PackedVector3Array()
	velocity.x = 0.0
	velocity.z = 0.0
	_log("IDLE")


# --------------------------------------------------------------------------
# Navigation
# --------------------------------------------------------------------------
## Chemin NavMesh de la position actuelle vers `world_point` (vide si échec).
func _compute_path(world_point: Vector3, check_snap: bool) -> PackedVector3Array:
	var map := nav_agent.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		_log("ÉCHEC : carte de navigation vide (NavMesh non baké ?)")
		return PackedVector3Array()

	# Recale le point sur le NavMesh (clic sur un mur, cible hors zone, etc.).
	var snapped := NavigationServer3D.map_get_closest_point(map, world_point)
	if check_snap and world_point.distance_to(snapped) > max_snap_distance:
		_log("ÉCHEC : clic trop loin du NavMesh")
		return PackedVector3Array()

	var path := NavigationServer3D.map_get_path(map, global_position, snapped, true)
	if path.size() < 2:
		return PackedVector3Array()
	return path


func _repath_to_target() -> bool:
	_repath_timer = repath_interval
	var path := _compute_path(_target.global_position, false)
	if path.is_empty():
		return false
	# Le chemin finit sur place : la cible est hors de portée mais inaccessible.
	if _flat_distance_to(path[path.size() - 1]) <= stop_distance:
		return false
	_path = path
	_path_index = 1
	return true


## Suit `_path` avec des distances HORIZONTALES (la hauteur de l'origine du
## joueur par rapport au NavMesh n'a aucune influence).
## Retourne true quand le bout du chemin est atteint.
func _follow_path(delta: float) -> bool:
	if _path.is_empty():
		return true

	var last_index := _path.size() - 1

	var to_final := _path[last_index] - global_position
	to_final.y = 0.0
	if to_final.length() <= stop_distance:
		return true

	while _path_index < last_index:
		var to_wp := _path[_path_index] - global_position
		to_wp.y = 0.0
		if to_wp.length() > waypoint_tolerance:
			break
		_path_index += 1

	var direction := _path[_path_index] - global_position
	direction.y = 0.0
	var remaining := direction.length()
	if remaining < 0.0001:
		return true
	direction /= remaining

	# Sur le dernier segment, on ne parcourt jamais plus que la distance restante.
	var effective_speed: float = get_effective_move_speed()
	var speed: float = effective_speed
	if _path_index == last_index:
		speed = minf(effective_speed, remaining / delta)

	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	_face_direction(direction, delta)
	return false


# --------------------------------------------------------------------------
# Physique / utilitaires
# --------------------------------------------------------------------------
func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity += get_gravity() * delta
		velocity.y = maxf(velocity.y, -max_fall_speed)


func _face_direction(direction: Vector3, delta: float) -> void:
	if visual_root == null:
		return
	var target_yaw := atan2(-direction.x, -direction.z)  # avant = -Z
	var weight := 1.0 - exp(-turn_speed * delta)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, weight)


func _flat_distance_to(point: Vector3) -> float:
	return _flat_distance(point, global_position)


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Filet de sécurité : coupe net si on pousse sans avancer.
func _check_stuck(delta: float) -> void:
	var real := get_real_velocity()
	real.y = 0.0
	if real.length() < get_effective_move_speed() * stuck_speed_ratio:
		_stuck_timer += delta
		if _stuck_timer >= stuck_timeout:
			_log("BLOQUÉ : vitesse réelle %.2f m/s depuis %.2f s" % [real.length(), _stuck_timer])
			_cancel_target()
			_go_idle()
	else:
		_stuck_timer = 0.0


## Retourne la vitesse de déplacement effective (incluant le bonus de SP active).
func get_effective_move_speed() -> float:
	return move_speed * SPManager.get_speed_multiplier()


func _on_weapon_changed(weapon: WeaponData) -> void:
	_combo.reset()
	held_sword.set_tint(weapon.blade_color if weapon != null else Color.WHITE)


# --------------------------------------------------------------------------
# Spécialiste (SP) — feedback visuel
# --------------------------------------------------------------------------
func _on_sp_activated(sp: SPData) -> void:
	_apply_sp_visual(sp)


func _on_sp_deactivated(_sp: SPData) -> void:
	_clear_sp_visual()


func _cache_visual_nodes() -> void:
	_mesh_instances.clear()
	_original_materials.clear()
	anim_player = null
	if visual_root == null:
		return

	var found_meshes: Array[Node] = visual_root.find_children("*", "MeshInstance3D", true, false)
	for node: Node in found_meshes:
		var mesh_node := node as MeshInstance3D
		if mesh_node != null:
			_mesh_instances.append(mesh_node)
			_original_materials.append(mesh_node.material_override)

	var found_anim_players: Array[Node] = visual_root.find_children("*", "AnimationPlayer", true, false)
	if not found_anim_players.is_empty():
		anim_player = found_anim_players[0] as AnimationPlayer
		if anim_player != null and not anim_player.animation_finished.is_connected(_on_animation_finished):
			anim_player.animation_finished.connect(_on_animation_finished)


func play_anim(anim_name: String, force_restart: bool = false, speed: float = 1.0, blend_time: float = -1.0) -> void:
	if anim_player == null or not is_instance_valid(anim_player):
		return
	if anim_name.is_empty() or not anim_player.has_animation(anim_name):
		return
	var blend: float = blend_time if blend_time >= 0.0 else anim_blend_time
	if anim_player.current_animation == anim_name and anim_player.is_playing():
		if not force_restart:
			return
		anim_player.play(anim_name, blend, speed)
		anim_player.seek(0.0, true)
		return
	anim_player.play(anim_name, blend, speed)


func _is_attack_animation(anim_name: StringName) -> bool:
	for step: AttackStep in attack_steps:
		if step.animation == anim_name:
			return true
	return false


func _on_animation_finished(anim_name: StringName) -> void:
	if _is_attack_animation(anim_name) or anim_name == anim_hurt:
		_is_playing_action_anim = false
	elif not anim_dodge.is_empty() and anim_name == anim_dodge:
		_dodge_played_anim = false
		_is_playing_action_anim = false


func _apply_sp_visual(sp: SPData) -> void:
	if _mesh_instances.is_empty() or sp == null:
		return
	held_sword.set_model(sp.weapon_scene)

	for i: int in range(_mesh_instances.size()):
		var mesh_node: MeshInstance3D = _mesh_instances[i]
		if not is_instance_valid(mesh_node):
			continue
		var original_mat: Material = _original_materials[i]
		var mat: StandardMaterial3D
		if original_mat is StandardMaterial3D:
			mat = (original_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		else:
			mat = StandardMaterial3D.new()
		mat.albedo_color = sp.sp_color
		mesh_node.material_override = mat


func _clear_sp_visual() -> void:
	held_sword.set_model(null)
	for i: int in range(_mesh_instances.size()):
		var mesh_node: MeshInstance3D = _mesh_instances[i]
		if is_instance_valid(mesh_node):
			mesh_node.material_override = _original_materials[i]


func reset_transient_state() -> void:
	_attack_buffer_timer = 0.0
	_dodge_buffer_timer = 0.0
	_buffered_attack_target = null
	_buffered_attack_health = null
	_attack_sequence_id += 1
	_is_attack_in_progress = false
	stop()
	_combo.reset()
	_set_invulnerable(false)
	_has_pending_click = false
	_is_playing_action_anim = false
	_dash_time_left = 0.0
	_dash_velocity = Vector3.ZERO
	_dash_damage = 0
	_dash_hit_targets.clear()
	_dodge_time_left = 0.0
	_dodge_invuln_left = 0.0
	Engine.time_scale = 1.0
	if camera != null:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()


func _on_player_died() -> void:
	reset_transient_state()
	_clear_sp_visual()
	if anim_player != null and anim_player.has_animation(anim_death):
		# Reste au sol jusqu'au changement de scène, même pendant le fondu.
		_is_playing_action_anim = true
		play_anim(String(anim_death), true)


func _on_leveled_up(_new_level: int) -> void:
	AudioManager.play_sfx("level_up", 0.0)
	for height: float in [0.3, 1.0, 1.8]:
		HitVFX.spawn(get_tree().current_scene, global_position + Vector3(0.0, height, 0.0), LEVEL_UP_COLOR, 1.8)


func shake_camera(intensity: float = 0.15, _duration: float = 0.18) -> void:
	if intensity > 0.0:
		CombatJuice.shake(intensity)


func _on_player_damage_taken(amount: int, _attacker: Node3D) -> void:
	if is_invulnerable():
		return
	AudioManager.play_sfx("player_hurt")
	_trigger_hit_flash()
	HitVFX.spawn(get_tree().current_scene, global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.25, 0.2), 0.9)
	_spawn_floating_damage(amount)
	CombatJuice.shake(player_hurt_shake)
	if _state == State.IDLE and not _is_playing_action_anim and anim_player != null \
			and anim_player.has_animation(anim_hurt):
		_is_playing_action_anim = true
		play_anim(String(anim_hurt), true, 1.0, attack_blend_time)


func _trigger_hit_flash() -> void:
	if _mesh_instances.is_empty():
		return

	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()

	for mesh_node: MeshInstance3D in _mesh_instances:
		if is_instance_valid(mesh_node):
			mesh_node.material_override = _flash_material

	_flash_tween = create_tween()
	_flash_tween.tween_interval(HIT_FLASH_DURATION)
	_flash_tween.tween_callback(_restore_after_hit_flash)


func _restore_after_hit_flash() -> void:
	if SPManager.active_sp != null:
		_apply_sp_visual(SPManager.active_sp)
	else:
		_clear_sp_visual()


func _spawn_floating_damage(amount: int) -> void:
	var dmg_node: Node = FLOATING_DAMAGE_SCENE.instantiate()
	var dmg := dmg_node as FloatingDamage
	if dmg == null:
		dmg_node.queue_free()
		return

	var parent_node: Node = get_tree().current_scene
	if parent_node == null:
		parent_node = get_parent()
	parent_node.add_child(dmg)
	dmg.global_position = global_position + Vector3(0.0, 2.0, 0.0)
	dmg.setup(amount, false, false, DAMAGE_TAKEN_COLOR)


# --------------------------------------------------------------------------
# Compétences actives de SP
# --------------------------------------------------------------------------
func get_skill_cooldown_left(slot_index: int) -> float:
	if SPManager.active_sp == null:
		return 0.0
	var sp_skills: Array[SkillData] = SPManager.active_sp.skills
	if slot_index < 0 or slot_index >= sp_skills.size():
		return 0.0
	var skill: SkillData = sp_skills[slot_index]
	if skill == null:
		return 0.0
	var cd_key: String = _get_skill_cooldown_key(skill, slot_index)
	if _skill_cooldowns.has(cd_key):
		return _skill_cooldowns[cd_key] as float
	return 0.0


func _get_skill_cooldown_key(skill: SkillData, slot_index: int) -> String:
	if not skill.skill_id.is_empty():
		return skill.skill_id
	return "%s_%d" % [SPManager.active_sp.sp_id, slot_index]


func _is_slot_key(key_event: InputEventKey, main_key: Key, keypad_key: Key) -> bool:
	return key_event.keycode == main_key \
		or key_event.physical_keycode == main_key \
		or key_event.keycode == keypad_key


func _try_use_skill(slot_index: int) -> void:
	if PlayerState.is_dead or SPManager.active_sp == null:
		return

	var sp_skills: Array[SkillData] = SPManager.active_sp.skills
	if slot_index < 0 or slot_index >= sp_skills.size():
		return

	var skill: SkillData = sp_skills[slot_index]
	if skill == null:
		return

	var cd_key: String = _get_skill_cooldown_key(skill, slot_index)
	var cd_left: float = _skill_cooldowns[cd_key] as float if _skill_cooldowns.has(cd_key) else 0.0
	if cd_left > 0.0:
		print("[Skill] %s en recharge (%.1fs)" % [skill.skill_name, cd_left])
		return

	if _state == State.DASHING or _state == State.DODGING:
		return

	# Une compétence qui vise un ennemi ne part pas, et ne se recharge pas, sans cible.
	var target_health: HealthComponent = null
	var destination: Variant = null
	if skill.skill_type == SkillData.SkillType.MARK or skill.skill_type == SkillData.SkillType.SHADOW_STEP:
		target_health = _find_skill_target(skill.dash_distance, get_viewport().get_mouse_position())
		if target_health == null:
			print("[Skill] %s : aucune cible à portée" % skill.skill_name)
			return
		if skill.skill_type == SkillData.SkillType.SHADOW_STEP:
			destination = _find_shadow_step_position(target_health.get_parent() as Node3D)
			if destination == null:
				print("[Skill] %s : cible inatteignable" % skill.skill_name)
				return

	_skill_cooldowns[cd_key] = skill.cooldown

	match skill.skill_type:
		SkillData.SkillType.AOE:
			_execute_aoe_skill(skill)
		SkillData.SkillType.DASH:
			_execute_dash_skill(skill)
		SkillData.SkillType.PROJECTILE:
			_execute_projectile_skill(skill)
		SkillData.SkillType.TELEPORT:
			_execute_teleport_skill(skill)
		SkillData.SkillType.SHADOW_STEP:
			_execute_shadow_step_skill(skill, target_health, destination as Vector3)
		SkillData.SkillType.MARK:
			_execute_mark_skill(skill, target_health)

	skill_used.emit(slot_index, skill.cooldown)


## Ennemi visé : sous le curseur, sinon près de lui, sinon celui que le joueur attaque déjà.
## Renvoie [code]null[/code] si cet ennemi est à plus de [param max_range] mètres.
func _find_skill_target(max_range: float, screen_pos: Vector2) -> HealthComponent:
	var health: HealthComponent = _find_enemy_at_cursor(screen_pos)
	if health == null and _is_target_valid():
		health = _target_health
	if health == null:
		return null
	var enemy := health.get_parent() as Node3D
	if enemy == null or _flat_distance_to(enemy.global_position) > max_range:
		return null
	return health


func _find_enemy_at_cursor(screen_pos: Vector2) -> HealthComponent:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var picked: HealthComponent = _pick_enemy(cam, screen_pos)
	if picked != null:
		return picked

	var hit: Variant = _get_cursor_plane_hit(screen_pos)
	if hit == null:
		return null
	var cursor: Vector3 = hit as Vector3
	var nearest: HealthComponent = null
	var nearest_distance: float = INF
	for health: HealthComponent in _collect_enemies_in_radius(skill_aim_radius, cursor):
		var enemy := health.get_parent() as Node3D
		if enemy == null:
			continue
		var distance: float = _flat_distance(enemy.global_position, cursor)
		if distance <= skill_aim_radius and distance < nearest_distance:
			nearest = health
			nearest_distance = distance
	return nearest


## Place libre à portée d'épée, derrière [param enemy] si possible, que le joueur pourrait
## rejoindre à pied. [code]null[/code] s'il n'y en a pas.
func _find_shadow_step_position(enemy: Node3D) -> Variant:
	var nav_map: RID = get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav_map) == 0:
		return null
	var center: Vector3 = enemy.global_position
	var behind: Vector3 = center - global_position
	behind.y = 0.0
	behind = behind.normalized() if behind.length_squared() > 0.001 else _get_facing_direction()

	for angle: float in SHADOW_STEP_ANGLES:
		var wanted: Vector3 = center + behind.rotated(Vector3.UP, deg_to_rad(angle)) * (attack_range - 0.1)
		var ground: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, wanted)
		if _flat_distance(ground, wanted) > SHADOW_STEP_SNAP:
			continue
		var path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, global_position, ground, true)
		if not path.is_empty() and _flat_distance(path[path.size() - 1], ground) <= SHADOW_STEP_SNAP:
			return Vector3(ground.x, global_position.y, ground.z)
	return null


func _execute_shadow_step_skill(skill: SkillData, target_health: HealthComponent, destination: Vector3) -> void:
	var enemy := target_health.get_parent() as Node3D
	var damage: int = roundi(weapon_manager.get_skill_damage() * skill.damage_multiplier)
	stop()
	_has_pending_click = false

	_spawn_teleport_vfx(global_position)
	global_position = destination
	_spawn_teleport_vfx(destination)
	AudioManager.play_sfx("skill_teleport")

	var dir: Vector3 = enemy.global_position - destination
	dir.y = 0.0
	dir = dir.normalized()
	if visual_root != null:
		visual_root.rotation.y = atan2(-dir.x, -dir.z)
	_play_shadow_step_attack()

	var recovery: float = weapon_manager.get_cooldown_duration() * shadow_step_recovery
	if weapon_manager.get_cooldown_remaining() < recovery:
		weapon_manager.start_cooldown(shadow_step_recovery)
	_set_target(enemy, target_health)

	HitVFX.spawn(get_tree().current_scene, enemy.global_position + Vector3(0.0, 1.0, 0.0), Color(0.75, 0.5, 1.0), 1.25)
	if enemy.has_method("mark_next_hit_heavy"):
		enemy.mark_next_hit_heavy()
	# Peut émettre `died` -> _on_target_died() nettoie la cible.
	target_health.take_damage(damage, self)
	if is_instance_valid(enemy) and enemy.has_method("apply_knockback"):
		enemy.apply_knockback(dir, melee_knockback_force)
	CombatJuice.shake(skill_hit_shake * 0.75)
	CombatJuice.hitstop(skill_hitstop_duration)
	print("[Skill] %s ! (%d dégâts)" % [skill.skill_name, damage])


func _play_shadow_step_attack() -> void:
	if shadow_step_attack == null or anim_player == null \
			or not anim_player.has_animation(shadow_step_attack.animation):
		return
	_is_playing_action_anim = true
	play_anim(shadow_step_attack.animation, true, 1.0, 0.0)
	anim_player.seek(shadow_step_attack.anim_hit_time, true)


func _execute_mark_skill(skill: SkillData, target_health: HealthComponent) -> void:
	var enemy := target_health.get_parent() as Node3D
	var color: Color = SPManager.active_sp.sp_color if SPManager.active_sp != null else Color.WHITE
	target_health.apply_mark(skill.mark_bonus, skill.mark_duration)
	MarkIndicator.attach(enemy, target_health, color, ground_height)
	HitVFX.spawn(get_tree().current_scene, enemy.global_position + Vector3(0.0, 1.0, 0.0), color, 1.2)
	AudioManager.play_sfx("skill_projectile")
	print("[Skill] %s sur %s ! (+%d %% de dégâts pendant %.1fs)" % [
		skill.skill_name,
		enemy.name,
		roundi(skill.mark_bonus * 100.0),
		skill.mark_duration,
	])


func _execute_aoe_skill(skill: SkillData) -> void:
	var damage: int = roundi(weapon_manager.get_skill_damage() * skill.damage_multiplier)
	var hit_healths: Array[HealthComponent] = _collect_enemies_in_radius(skill.radius)
	var hit_count: int = 0

	for health: HealthComponent in hit_healths:
		if is_instance_valid(health) and health.current_health > 0:
			var enemy_node: Node3D = health.get_parent() as Node3D
			var hit_pos: Vector3 = (enemy_node.global_position if is_instance_valid(enemy_node) else global_position) + Vector3(0.0, 1.0, 0.0)
			if is_instance_valid(enemy_node) and enemy_node.has_method("mark_next_hit_heavy"):
				enemy_node.mark_next_hit_heavy()
			HitVFX.spawn(get_tree().current_scene, hit_pos, Color(0.45, 0.85, 1.0), 1.4)
			health.take_damage(damage, self)
			hit_count += 1
			if is_instance_valid(enemy_node) and enemy_node.has_method("apply_knockback"):
				var dir: Vector3 = enemy_node.global_position - global_position
				dir.y = 0.0
				enemy_node.apply_knockback(dir, skill_knockback_force)

	AudioManager.play_sfx("skill_aoe")
	_spawn_aoe_vfx(skill.radius)
	if hit_count > 0:
		CombatJuice.shake(skill_hit_shake)
		CombatJuice.hitstop(skill_hitstop_duration)
	print("[Skill] %s ! (%d dégâts sur %d ennemi(s), rayon %.1fm)" % [
		skill.skill_name,
		damage,
		hit_healths.size(),
		skill.radius,
	])


func _collect_enemies_in_radius(radius: float, center: Vector3 = global_position) -> Array[HealthComponent]:
	var result: Array[HealthComponent] = []

	# 1. Requête physique sur le layer des ennemis (enemy_mask)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 4.0

	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = enemy_mask

	var hits: Array[Dictionary] = get_world_3d().direct_space_state.intersect_shape(query)
	for hit_dict: Dictionary in hits:
		var collider := hit_dict.get("collider") as Node
		if collider == null:
			continue
		var health := _find_health_component(collider)
		if health != null and health.current_health > 0 and not result.has(health):
			result.append(health)

	# 2. Sécurité via groupe "enemy" (si un ennemi est sur un autre calque physique)
	for enemy_node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy_3d := enemy_node as Node3D
		if enemy_3d == null or _flat_distance(enemy_3d.global_position, center) > radius:
			continue
		var health := _find_health_component(enemy_3d)
		if health != null and health.current_health > 0 and not result.has(health):
			result.append(health)

	return result


func _spawn_aoe_vfx(radius: float) -> void:
	var vfx := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.08
	cyl.radial_segments = 32

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var base_color: Color = SPManager.active_sp.sp_color if SPManager.active_sp != null else Color.GOLD
	mat.albedo_color = Color(base_color.r, base_color.g, base_color.b, 0.55)

	vfx.mesh = cyl
	vfx.material_override = mat
	vfx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var parent_node: Node = get_tree().current_scene
	if parent_node == null:
		parent_node = get_parent()
	parent_node.add_child(vfx)
	vfx.global_position = Vector3(global_position.x, ground_height + 0.05, global_position.z)
	vfx.scale = Vector3(0.15, 1.0, 0.15)

	var tween: Tween = vfx.create_tween()
	tween.set_parallel(true)
	tween.tween_property(vfx, "scale", Vector3.ONE, SKILL_VFX_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, SKILL_VFX_DURATION)
	tween.chain().tween_callback(vfx.queue_free)


func _execute_dash_skill(skill: SkillData) -> void:
	var dir: Vector3 = _get_cursor_direction()
	stop()
	_has_pending_click = false

	_dash_time_left = DASH_DURATION
	_dash_velocity = dir * (skill.dash_distance / DASH_DURATION)
	_dash_damage = roundi(weapon_manager.get_skill_damage() * skill.damage_multiplier) if skill.damage_multiplier > 0.0 else 0
	_dash_hit_radius = skill.radius if skill.radius > 0.0 else 1.6
	_dash_direction = dir
	_dash_hit_targets.clear()
	_state = State.DASHING

	if visual_root != null:
		visual_root.rotation.y = atan2(-dir.x, -dir.z)

	AudioManager.play_sfx("skill_dash")
	shake_camera(0.1, 0.14)
	_apply_dash_impact()
	print("[Skill] %s ! (Dash %.1fm, %d dégâts d'impact)" % [skill.skill_name, skill.dash_distance, _dash_damage])


func _update_dash(delta: float) -> void:
	_dash_time_left -= delta
	velocity.x = _dash_velocity.x
	velocity.z = _dash_velocity.z
	_apply_dash_impact()
	if _dash_time_left <= 0.0:
		_dash_damage = 0
		_dash_hit_targets.clear()
		_dash_velocity = Vector3.ZERO
		_go_idle()


func _apply_dash_impact() -> void:
	if _dash_damage <= 0:
		return

	var hit_healths: Array[HealthComponent] = _collect_enemies_in_radius(_dash_hit_radius)
	var hit_count: int = 0

	for health: HealthComponent in hit_healths:
		if not is_instance_valid(health) or health.current_health <= 0 or _dash_hit_targets.has(health):
			continue
		_dash_hit_targets.append(health)
		var enemy_node: Node3D = health.get_parent() as Node3D
		var hit_pos: Vector3 = (enemy_node.global_position if is_instance_valid(enemy_node) else global_position) + Vector3(0.0, 1.0, 0.0)
		if is_instance_valid(enemy_node) and enemy_node.has_method("mark_next_hit_heavy"):
			enemy_node.mark_next_hit_heavy()
		HitVFX.spawn(get_tree().current_scene, hit_pos, Color(1.0, 0.55, 0.25), 1.25)
		health.take_damage(_dash_damage, self)
		hit_count += 1
		if is_instance_valid(enemy_node) and enemy_node.has_method("apply_knockback"):
			var kb_dir: Vector3 = _dash_direction
			if kb_dir.length_squared() <= 0.0001:
				kb_dir = enemy_node.global_position - global_position
				kb_dir.y = 0.0
			enemy_node.apply_knockback(kb_dir, skill_knockback_force)

	if hit_count > 0:
		CombatJuice.shake(skill_hit_shake * 0.85)
		CombatJuice.hitstop(skill_hitstop_duration * 0.75)


func _execute_projectile_skill(skill: SkillData) -> void:
	var dir: Vector3 = _get_cursor_direction()
	var damage: int = roundi(weapon_manager.get_skill_damage() * skill.damage_multiplier)

	var projectile_node: Node = SKILL_PROJECTILE_SCENE.instantiate()
	var projectile := projectile_node as SkillProjectile
	if projectile == null:
		projectile_node.queue_free()
		return

	var parent_node: Node = get_tree().current_scene
	if parent_node == null:
		parent_node = get_parent()
	parent_node.add_child(projectile)

	projectile.global_position = Vector3(global_position.x, global_position.y, global_position.z) + dir * 0.8
	projectile.setup(dir, skill.projectile_speed, damage, self)

	if visual_root != null:
		visual_root.rotation.y = atan2(-dir.x, -dir.z)

	AudioManager.play_sfx("skill_projectile")
	shake_camera(0.1, 0.12)
	print("[Skill] %s ! (Projectile %d dégâts)" % [skill.skill_name, damage])


func _execute_teleport_skill(skill: SkillData) -> void:
	var start_pos: Vector3 = global_position
	var raw_target: Vector3 = _get_teleport_target(skill.dash_distance)
	var safe_pos: Vector3 = raw_target

	var nav_map: RID = get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav_map) != 0:
		var snapped: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, raw_target)
		safe_pos = Vector3(snapped.x, start_pos.y, snapped.z)

	var move_dir: Vector3 = safe_pos - start_pos
	move_dir.y = 0.0

	stop()
	_has_pending_click = false

	_spawn_teleport_vfx(start_pos)
	global_position = safe_pos
	_spawn_teleport_vfx(safe_pos)
	AudioManager.play_sfx("skill_teleport")

	if move_dir.length_squared() > 0.001 and visual_root != null:
		move_dir = move_dir.normalized()
		visual_root.rotation.y = atan2(-move_dir.x, -move_dir.z)

	var aoe_damage: int = 0
	var hit_count: int = 0
	if skill.damage_multiplier > 0.0:
		var aoe_radius: float = skill.radius if skill.radius > 0.0 else 2.2
		aoe_damage = roundi(weapon_manager.get_skill_damage() * skill.damage_multiplier)
		var hit_healths: Array[HealthComponent] = _collect_enemies_in_radius(aoe_radius)
		for health: HealthComponent in hit_healths:
			if is_instance_valid(health) and health.current_health > 0:
				var enemy_node: Node3D = health.get_parent() as Node3D
				var hit_pos: Vector3 = (enemy_node.global_position if is_instance_valid(enemy_node) else global_position) + Vector3(0.0, 1.0, 0.0)
				HitVFX.spawn(get_tree().current_scene, hit_pos, Color(0.35, 0.75, 1.0), 1.15)
				health.take_damage(aoe_damage, self)
				hit_count += 1
				if is_instance_valid(enemy_node) and enemy_node.has_method("apply_knockback"):
					var kb_dir: Vector3 = enemy_node.global_position - global_position
					kb_dir.y = 0.0
					enemy_node.apply_knockback(kb_dir, skill_knockback_force * 0.7)
		_spawn_aoe_vfx(aoe_radius)
		if hit_count > 0:
			CombatJuice.shake(skill_hit_shake * 0.65)

	print("[Skill] %s ! (Téléportation %.1fm, AoE %d dégâts sur %d ennemi(s))" % [
		skill.skill_name,
		start_pos.distance_to(safe_pos),
		aoe_damage,
		hit_count,
	])


func _get_teleport_target(max_distance: float) -> Vector3:
	var hit: Variant = _get_cursor_plane_hit()
	if hit != null:
		var delta_pos: Vector3 = (hit as Vector3) - global_position
		delta_pos.y = 0.0
		var dist: float = delta_pos.length()
		if dist > 0.001:
			var clamped_dist: float = minf(dist, max_distance)
			return global_position + (delta_pos / dist) * clamped_dist

	return global_position + _get_facing_direction() * max_distance


func _spawn_teleport_vfx(world_pos: Vector3) -> void:
	var vfx := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.65
	cyl.bottom_radius = 0.65
	cyl.height = 2.4
	cyl.radial_segments = 24

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var base_color: Color = SPManager.active_sp.sp_color if SPManager.active_sp != null else Color(0.2, 0.65, 1.0, 1.0)
	mat.albedo_color = Color(base_color.r, base_color.g, base_color.b, 0.65)

	vfx.mesh = cyl
	vfx.material_override = mat
	vfx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var parent_node: Node = get_tree().current_scene
	if parent_node == null:
		parent_node = get_parent()
	parent_node.add_child(vfx)
	vfx.global_position = Vector3(world_pos.x, ground_height + 1.2, world_pos.z)

	var tween: Tween = vfx.create_tween()
	tween.set_parallel(true)
	tween.tween_property(vfx, "scale", Vector3(0.2, 1.2, 0.2), SKILL_VFX_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, SKILL_VFX_DURATION)
	tween.chain().tween_callback(vfx.queue_free)


func _get_cursor_plane_hit(mouse_pos: Vector2 = get_viewport().get_mouse_position()) -> Variant:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var ray_origin: Vector3 = cam.project_ray_origin(mouse_pos)
	var ray_dir: Vector3 = cam.project_ray_normal(mouse_pos)
	var player_plane := Plane(Vector3.UP, global_position.y)
	return player_plane.intersects_ray(ray_origin, ray_dir)


func _get_facing_direction() -> Vector3:
	var facing: Vector3 = -visual_root.global_transform.basis.z if visual_root != null else -global_transform.basis.z
	facing.y = 0.0
	if facing.length_squared() > 0.001:
		return facing.normalized()
	return Vector3.FORWARD


func _get_cursor_direction() -> Vector3:
	var hit: Variant = _get_cursor_plane_hit()
	if hit != null:
		var to_cursor: Vector3 = (hit as Vector3) - global_position
		to_cursor.y = 0.0
		if to_cursor.length_squared() > 0.001:
			return to_cursor.normalized()

	return _get_facing_direction()


func _log(msg: String) -> void:
	if debug_log:
		print("[Player] ", msg)


# --------------------------------------------------------------------------
# Esquive, i-frames & Input Buffering
# --------------------------------------------------------------------------
func _ensure_dodge_input_action() -> void:
	if InputMap.has_action(&"dodge"):
		return
	InputMap.add_action(&"dodge")
	var key_event := InputEventKey.new()
	key_event.keycode = KEY_SPACE
	key_event.physical_keycode = KEY_SPACE
	InputMap.action_add_event(&"dodge", key_event)


func _is_key_used_in_input_map(target_key: Key) -> bool:
	for action_name: StringName in InputMap.get_actions():
		for ev: InputEvent in InputMap.action_get_events(action_name):
			var key_ev := ev as InputEventKey
			if key_ev != null and (key_ev.keycode == target_key or key_ev.physical_keycode == target_key):
				return true
	return false


func _set_invulnerable(enabled: bool) -> void:
	_is_invulnerable = enabled
	if health_component != null:
		health_component.is_invulnerable = enabled


func _can_start_dodge() -> bool:
	return not PlayerState.is_dead \
		and not get_tree().paused \
		and (health_component == null or health_component.current_health > 0) \
		and _dodge_cooldown_timer <= 0.0 \
		and _state != State.DODGING \
		and _state != State.DASHING


func _start_dodge() -> void:
	_dodge_direction = _get_dodge_direction()
	_attack_buffer_timer = 0.0
	_buffered_attack_target = null
	_buffered_attack_health = null
	_cancel_attack()
	_clear_target()
	_path = PackedVector3Array()
	_stuck_timer = 0.0
	_state = State.DODGING

	_dodge_time_left = maxf(0.01, dodge_duration)
	_dodge_invuln_left = maxf(0.0, dodge_invuln_duration)
	_set_invulnerable(_dodge_invuln_left > 0.0)

	_dodge_cooldown_total = maxf(0.0, dodge_cooldown * PlayerState.get_dodge_cooldown_multiplier())
	_dodge_cooldown_timer = _dodge_cooldown_total
	dodge_cooldown_updated.emit(_dodge_cooldown_timer, _dodge_cooldown_total)
	AudioManager.play_sfx("dodge")

	if visual_root != null:
		visual_root.rotation.y = atan2(-_dodge_direction.x, -_dodge_direction.z)

	_dodge_played_anim = false
	if anim_player != null and is_instance_valid(anim_player) \
			and not anim_dodge.is_empty() and anim_player.has_animation(anim_dodge):
		_is_playing_action_anim = true
		_dodge_played_anim = true
		# Le geste dure exactement le temps de l'esquive.
		var dodge_anim_speed: float = anim_player.get_animation(anim_dodge).length / _dodge_time_left
		play_anim(String(anim_dodge), true, dodge_anim_speed, attack_blend_time)
	else:
		_apply_dodge_tilt()


func _update_dodge(delta: float) -> void:
	_dodge_time_left = maxf(0.0, _dodge_time_left - delta)
	var total_duration: float = maxf(0.001, dodge_duration)
	var progress: float = clampf(1.0 - (_dodge_time_left / total_duration), 0.0, 1.0)
	var speed: float = lerpf(dodge_speed, dodge_speed * 0.45, progress)

	velocity.x = _dodge_direction.x * speed
	velocity.z = _dodge_direction.z * speed

	if visual_root != null:
		visual_root.rotation.y = atan2(-_dodge_direction.x, -_dodge_direction.z)

	if _dodge_time_left <= 0.0:
		_finish_dodge()


func _finish_dodge() -> void:
	_cancel_dodge()
	_go_idle()


func _cancel_dodge() -> void:
	_dodge_time_left = 0.0
	_dodge_invuln_left = 0.0
	_set_invulnerable(false)
	_clear_dodge_tilt()
	if _dodge_played_anim or _state == State.DODGING:
		_dodge_played_anim = false
		_is_playing_action_anim = false


func _apply_dodge_tilt() -> void:
	if visual_root == null:
		return
	if not _has_dodge_tilt:
		_visual_root_base_rotation_x = visual_root.rotation.x
		_visual_root_base_rotation_z = visual_root.rotation.z
		_has_dodge_tilt = true
	visual_root.rotation.x = _visual_root_base_rotation_x - deg_to_rad(18.0)


func _clear_dodge_tilt() -> void:
	if _has_dodge_tilt and visual_root != null and is_instance_valid(visual_root):
		visual_root.rotation.x = _visual_root_base_rotation_x
		visual_root.rotation.z = _visual_root_base_rotation_z
	_has_dodge_tilt = false


func _get_dodge_direction() -> Vector3:
	var input_vec: Vector2 = _get_directional_input()
	if input_vec.length_squared() > 0.001:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var cam_forward: Vector3 = -cam.global_transform.basis.z
			cam_forward.y = 0.0
			var cam_right: Vector3 = cam.global_transform.basis.x
			cam_right.y = 0.0
			if cam_forward.length_squared() > 0.0001 and cam_right.length_squared() > 0.0001:
				var cam_dir: Vector3 = cam_right.normalized() * input_vec.x - cam_forward.normalized() * input_vec.y
				cam_dir.y = 0.0
				if cam_dir.length_squared() > 0.0001:
					return cam_dir.normalized()
		var fallback_dir := Vector3(input_vec.x, 0.0, input_vec.y)
		if fallback_dir.length_squared() > 0.0001:
			return fallback_dir.normalized()

	var flat_vel := Vector3(velocity.x, 0.0, velocity.z)
	if flat_vel.length_squared() > 0.04:
		return flat_vel.normalized()

	return _get_facing_direction()


func _get_directional_input() -> Vector2:
	if InputMap.has_action(&"move_left") and InputMap.has_action(&"move_right") \
			and InputMap.has_action(&"move_forward") and InputMap.has_action(&"move_backward"):
		return Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_backward")
	if InputMap.has_action(&"ui_left") and InputMap.has_action(&"ui_right") \
			and InputMap.has_action(&"ui_up") and InputMap.has_action(&"ui_down"):
		return Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	return Vector2.ZERO


func _arm_attack_buffer(target: Node3D, health: HealthComponent) -> void:
	_attack_buffer_timer = attack_buffer_time
	_buffered_attack_target = target
	_buffered_attack_health = health


func _buffer_attack_from_click(screen_pos: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var health := _pick_enemy(cam, screen_pos)
	if health == null:
		return
	var body := health.get_parent() as Node3D
	if body != null:
		_arm_attack_buffer(body, health)


func _can_execute_buffered_attack() -> bool:
	return not PlayerState.is_dead \
		and not get_tree().paused \
		and (health_component == null or health_component.current_health > 0) \
		and _state != State.DODGING \
		and _state != State.DASHING \
		and not _is_attack_in_progress \
		and weapon_manager.can_attack


func _consume_buffered_attack() -> void:
	if PlayerState.is_dead or get_tree().paused or _state == State.DODGING or _state == State.DASHING \
			or (health_component != null and health_component.current_health <= 0):
		return
	_attack_buffer_timer = 0.0
	var target: Node3D = _buffered_attack_target
	var target_health: HealthComponent = _buffered_attack_health
	_buffered_attack_target = null
	_buffered_attack_health = null

	if not (is_instance_valid(target) and is_instance_valid(target_health) and target_health.current_health > 0):
		if _is_target_valid():
			target = _target
			target_health = _target_health
		else:
			return

	_set_target(target, target_health)
	if _state == State.ATTACKING and _is_target_valid() and weapon_manager.can_attack and not _is_attack_in_progress:
		_perform_attack()
