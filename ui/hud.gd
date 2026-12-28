## Minimalist HUD displaying player HP, potions, gear/ore, quest progress, SP state, skills, and death banner.
##
## Root Control uses MOUSE_FILTER_IGNORE so clicks pass through to the 3D world.
class_name HUD
extends CanvasLayer

# ── Colors ───────────────────────────────────────────────
const COLOR_QUEST_ACTIVE: Color = Color(0.92, 0.92, 0.95, 1.0)
const COLOR_QUEST_DONE: Color = Color(0.35, 0.95, 0.45, 1.0)
const COLOR_SP_LOCKED: Color = Color(0.65, 0.65, 0.70, 1.0)
const COLOR_SP_READY: Color = Color(0.95, 0.95, 1.0, 1.0)
const COLOR_POTION_CD: Color = Color(0.95, 0.55, 0.35, 1.0)
const COLOR_POTION_READY: Color = Color(0.92, 0.92, 0.95, 1.0)
const COLOR_POTION_EMPTY: Color = Color(0.65, 0.65, 0.70, 1.0)
const SP_UNLOCK_HOLD_DURATION: float = 6.0
const LEVEL_UP_HOLD_DURATION: float = 2.2
const LEVEL_UP_FADE_DURATION: float = 0.6
const SKILL_SLOT_SCENE: PackedScene = preload("res://ui/skill_slot.tscn")
const SECOND_PRESS_PROMPT_SCENE: PackedScene = preload("res://ui/second_press_prompt.tscn")
## Écart sous les pieds du joueur, en pixels.
const SECOND_PRESS_OFFSET: Vector2 = Vector2(0.0, 46.0)

# ── UI Nodes ─────────────────────────────────────────────
@onready var health_bar: ProgressBar = $RootControl/HealthBar
@onready var health_label: Label = $RootControl/HealthBar/HealthLabel
@onready var xp_bar: ProgressBar = $RootControl/XPBar
@onready var xp_label: Label = $RootControl/XPBar/XPLabel
@onready var points_reminder: Label = $RootControl/PointsReminder
@onready var level_up_panel: PanelContainer = $RootControl/LevelUpPanel
@onready var sp_unlock_panel: PanelContainer = $RootControl/SPUnlockPanel
@onready var sp_unlock_label: Label = $RootControl/SPUnlockPanel/SPUnlockLabel
@onready var level_up_label: Label = $RootControl/LevelUpPanel/LevelUpLabel
@onready var quest_title_label: Label = $RootControl/QuestPanel/QuestVBox/QuestTitleLabel
@onready var quest_status_label: Label = $RootControl/QuestPanel/QuestVBox/QuestStatusLabel
@onready var sp_label: Label = $RootControl/SPPanel/SPLabel
@onready var gear_label: Label = $RootControl/GearPanel/GearLabel
@onready var potion_label: Label = $RootControl/PotionPanel/PotionLabel
@onready var death_panel: PanelContainer = $RootControl/DeathPanel
@onready var boss_panel: PanelContainer = $RootControl/TopBars/BossPanel
@onready var boss_name_label: Label = $RootControl/TopBars/BossPanel/BossVBox/BossNameLabel
@onready var boss_health_bar: ProgressBar = $RootControl/TopBars/BossPanel/BossVBox/BossHealthBar
@onready var boss_hp_label: Label = $RootControl/TopBars/BossPanel/BossVBox/BossHealthBar/BossHPLabel
@onready var boss_deselect_button: Button = $RootControl/TopBars/BossPanel/DeselectButton
@onready var target_panel: TargetPanel = $RootControl/TopBars/TargetPanel
@onready var save_notification_panel: PanelContainer = $RootControl/SaveNotificationPanel
@onready var save_notification_label: Label = $RootControl/SaveNotificationPanel/SaveNotificationLabel
@onready var skill_bar: HBoxContainer = $RootControl/SkillBar
@onready var second_press_box: VBoxContainer = $RootControl/SecondPressBox

# ── Runtime state ────────────────────────────────────────
var _skill_slots: Array[SkillSlot] = []
## Un rappel par case, montré sous le joueur quand elle attend une deuxième pression.
var _second_press_prompts: Array[SecondPressPrompt] = []
var _weapon_manager: WeaponManager = null
var _player_controller: PlayerController = null
var _was_potion_on_cd: bool = false
var _active_boss: Node = null
var _save_notif_tween: Tween = null
var _level_up_tween: Tween = null
var _sp_unlock_tween: Tween = null


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	# Connexions immédiates aux Autoloads avant tout await.
	PlayerState.hp_changed.connect(_on_health_changed)
	PlayerState.potions_changed.connect(_on_potions_changed)
	PlayerState.player_died.connect(_on_player_died)
	PlayerState.player_respawned.connect(_on_player_respawned)
	PlayerState.xp_changed.connect(_on_xp_changed)
	PlayerState.stats_changed.connect(_refresh_points_reminder)
	PlayerState.leveled_up.connect(_on_leveled_up)

	QuestManager.quest_started.connect(_on_quest_started)
	QuestManager.quest_updated.connect(_on_quest_updated)
	QuestManager.quest_completed.connect(_on_quest_completed)
	QuestManager.quests_restored.connect(_refresh_quest_display)

	SPManager.sp_unlocked.connect(_on_sp_unlocked)
	SPManager.sp_gained.connect(_announce_new_sps)
	SPManager.sp_toggled.connect(_on_sp_toggled)
	SPManager.selected_sp_changed.connect(_on_selected_sp_changed)
	SPManager.variants_changed.connect(_refresh_skill_bar)
	InventoryManager.resource_changed.connect(_on_resource_changed)
	InventoryManager.equipped_weapon_changed.connect(_on_weapon_changed)
	PlayerState.armor_upgraded.connect(_on_armor_upgraded)
	SaveManager.game_saved.connect(_on_game_saved)
	SaveManager.game_loaded.connect(_on_game_loaded)

	_on_health_changed(PlayerState.current_hp, PlayerState.max_hp)
	_on_xp_changed(PlayerState.xp, PlayerState.get_xp_to_next())
	_refresh_potion_display()
	death_panel.visible = PlayerState.is_dead
	boss_panel.visible = false
	target_panel.show_target(null)
	target_panel.deselect_button.pressed.connect(_on_deselect_pressed)
	boss_deselect_button.pressed.connect(_on_deselect_pressed)
	save_notification_panel.visible = false
	save_notification_panel.modulate.a = 0.0

	_refresh_quest_display()
	_refresh_sp_display()
	_refresh_skill_bar()
	_refresh_gear_display()
	_announce_new_sps()

	get_tree().node_added.connect(_on_tree_node_added)
	for boss_node: Node in get_tree().get_nodes_in_group(&"boss"):
		_connect_boss(boss_node)

	await _connect_player()


func _exit_tree() -> void:
	if _save_notif_tween != null and _save_notif_tween.is_valid():
		_save_notif_tween.kill()
	if _level_up_tween != null and _level_up_tween.is_valid():
		_level_up_tween.kill()
	_disconnect_player_signals()
	if get_tree() != null and get_tree().node_added.is_connected(_on_tree_node_added):
		get_tree().node_added.disconnect(_on_tree_node_added)


func _unhandled_input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return

	if key_event.keycode == KEY_F9:
		SaveManager.save_game()
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_DELETE and key_event.ctrl_pressed:
		SaveManager.delete_save()
		print("[HUD] Sauvegarde supprimée (Ctrl+Suppr).")
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	_refresh_skill_cooldowns()

	var potion_cd: float = PlayerState.get_potion_cooldown_left()
	if potion_cd > 0.0:
		_was_potion_on_cd = true
		_refresh_potion_display()
	elif _was_potion_on_cd:
		_was_potion_on_cd = false
		_refresh_potion_display()


# ── Initialization helpers ───────────────────────────────

func _connect_player() -> void:
	if not is_inside_tree():
		return
	var player: Node = get_tree().get_first_node_in_group(&"player")

	# Si le HUD a été instancié avant Player._ready(), on attend une frame.
	if player == null:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		player = get_tree().get_first_node_in_group(&"player")

	var player_controller := player as PlayerController
	if player_controller != null:
		_bind_player(player_controller)


func _bind_player(player_controller: PlayerController) -> void:
	if player_controller == null or not is_instance_valid(player_controller):
		return

	if _player_controller != player_controller:
		_disconnect_player_signals()
		_player_controller = player_controller
		player_controller.selection.changed.connect(_on_selection_changed)
		_on_selection_changed(player_controller.get_selected_health())

	_refresh_skill_bar()

	_weapon_manager = player_controller.weapon_manager
	if _weapon_manager != null and is_instance_valid(_weapon_manager):
		if not _weapon_manager.weapon_upgraded.is_connected(_on_weapon_upgraded):
			_weapon_manager.weapon_upgraded.connect(_on_weapon_upgraded)
		if not _weapon_manager.weapon_changed.is_connected(_on_weapon_changed):
			_weapon_manager.weapon_changed.connect(_on_weapon_changed)
	_refresh_gear_display()


func _disconnect_player_signals() -> void:
	if is_instance_valid(_player_controller) and _player_controller.selection.changed.is_connected(_on_selection_changed):
		_player_controller.selection.changed.disconnect(_on_selection_changed)
	_player_controller = null

	if _weapon_manager != null and is_instance_valid(_weapon_manager):
		if _weapon_manager.weapon_upgraded.is_connected(_on_weapon_upgraded):
			_weapon_manager.weapon_upgraded.disconnect(_on_weapon_upgraded)
		if _weapon_manager.weapon_changed.is_connected(_on_weapon_changed):
			_weapon_manager.weapon_changed.disconnect(_on_weapon_changed)
	_weapon_manager = null


# ── Display refreshers ───────────────────────────────────

func _refresh_quest_display() -> void:
	var active_quests: Array[QuestData] = QuestManager.get_active_quests()
	if not active_quests.is_empty():
		var quest: QuestData = active_quests[0]
		var current: int = QuestManager.get_quest_progress(quest.quest_id)
		_show_quest_progress(quest, current, quest.required_amount)
		return

	var completed_quests: Array[QuestData] = QuestManager.get_completed_quests()
	if not completed_quests.is_empty():
		var last_done: QuestData = completed_quests[completed_quests.size() - 1]
		_show_quest_completed(last_done)
		return

	quest_title_label.text = "Quête"
	quest_status_label.text = "Aucune quête active"
	quest_status_label.modulate = COLOR_QUEST_ACTIVE


func _show_quest_progress(quest: QuestData, current: int, required: int) -> void:
	quest_title_label.text = quest.title
	var target: String = quest.target_name if not quest.target_name.is_empty() else quest.target_id
	if current >= required:
		quest_status_label.text = "%s : %d / %d (Voir le PNJ)" % [target, current, required]
		quest_status_label.modulate = Color.GOLD
	else:
		quest_status_label.text = "%s : %d / %d" % [target, current, required]
		quest_status_label.modulate = COLOR_QUEST_ACTIVE


func _show_quest_completed(quest: QuestData) -> void:
	quest_title_label.text = quest.title
	quest_status_label.text = "Quête terminée !"
	quest_status_label.modulate = COLOR_QUEST_DONE


func _refresh_sp_display() -> void:
	var unlocked_count: int = SPManager.unlocked_sps.size()
	if unlocked_count == 0:
		sp_label.text = "SP : Verrouillée"
		sp_label.modulate = COLOR_SP_LOCKED
		return

	var is_active: bool = SPManager.active_sp != null
	var sp: SPData = SPManager.get_selected_sp()
	var keys: String = "[P] Sorts  [R] Changer  [T] %s" if unlocked_count > 1 else "[P] Sorts  [T] %s"
	sp_label.text = "%s%s\n%s" % [sp.sp_name, "" if is_active else " (inactive)", keys % ("Retirer" if is_active else "Activer")]
	sp_label.modulate = sp.sp_color if is_active else COLOR_SP_READY


func _refresh_gear_display() -> void:
	var weapon_name: String = "Épée"
	var level: int = InventoryManager.weapon_upgrade_level
	if _weapon_manager != null and is_instance_valid(_weapon_manager):
		level = _weapon_manager.upgrade_level
		if _weapon_manager.current_weapon != null and not String(_weapon_manager.current_weapon.name).is_empty():
			weapon_name = String(_weapon_manager.current_weapon.name)
	elif InventoryManager.equipped_weapon != null and not String(InventoryManager.equipped_weapon.name).is_empty():
		weapon_name = String(InventoryManager.equipped_weapon.name)

	var armor_level: int = PlayerState.armor_level
	var ore: int = InventoryManager.get_resource("minerai")
	var gold: int = InventoryManager.get_gold()
	gear_label.text = "%s +%d | Armure +%d | Minerai : %d | Or : %d" % [weapon_name, level, armor_level, ore, gold]


func _refresh_potion_display() -> void:
	var cd: float = PlayerState.get_potion_cooldown_left()
	if cd > 0.0:
		potion_label.text = "Potions [4] : %d/%d (%.1fs)" % [
			PlayerState.current_potions,
			PlayerState.max_potions,
			cd,
		]
		potion_label.modulate = COLOR_POTION_CD
	elif PlayerState.current_potions <= 0:
		potion_label.text = "Potions [4] : 0/%d" % PlayerState.max_potions
		potion_label.modulate = COLOR_POTION_EMPTY
	else:
		potion_label.text = "Potions [4] : %d/%d" % [
			PlayerState.current_potions,
			PlayerState.max_potions,
		]
		potion_label.modulate = COLOR_POTION_READY


## Une case par compétence disponible, quel que soit leur nombre.
func _refresh_skill_bar() -> void:
	for slot: SkillSlot in _skill_slots:
		skill_bar.remove_child(slot)
		slot.queue_free()
	_skill_slots.clear()
	for prompt: SecondPressPrompt in _second_press_prompts:
		second_press_box.remove_child(prompt)
		prompt.queue_free()
	_second_press_prompts.clear()
	skill_bar.visible = is_instance_valid(_player_controller)
	if not skill_bar.visible:
		return

	var skills: Array[SkillData] = _player_controller.skills.get_skills()
	for i: int in skills.size():
		var slot: SkillSlot = SKILL_SLOT_SCENE.instantiate()
		skill_bar.add_child(slot)
		slot.setup(skills[i].skill_name, PlayerSkills.get_key_label(i))
		_skill_slots.append(slot)
		var prompt: SecondPressPrompt = SECOND_PRESS_PROMPT_SCENE.instantiate()
		second_press_box.add_child(prompt)
		prompt.setup(PlayerSkills.get_key_label(i))
		_second_press_prompts.append(prompt)
	_refresh_skill_cooldowns()


func _refresh_skill_cooldowns() -> void:
	if not is_instance_valid(_player_controller):
		return
	var skills: PlayerSkills = _player_controller.skills
	for i: int in _skill_slots.size():
		var second_press: SecondPress = skills.get_second_press(i)
		_second_press_prompts[i].refresh(second_press)
		if second_press == null:
			_skill_slots[i].show_cooldown(skills.get_cooldown_left(i), skills.get_cooldown(i))
		else:
			_skill_slots[i].show_second_press(second_press)
	_follow_player()


## Garde les rappels sous les pieds du joueur.
func _follow_player() -> void:
	var camera: Camera3D = _player_controller.camera
	if camera == null or not camera.is_inside_tree():
		return
	var point: Vector2 = camera.unproject_position(_player_controller.global_position) + SECOND_PRESS_OFFSET
	second_press_box.set_begin(point)
	second_press_box.set_end(point)


# ── Signal callbacks ─────────────────────────────────────

func _on_health_changed(current_hp: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	health_bar.value = current_hp
	health_label.text = "%d / %d" % [current_hp, max_hp]


func _on_xp_changed(xp: int, xp_to_next: int) -> void:
	var is_max: bool = PlayerState.is_max_level()
	xp_bar.max_value = xp_to_next
	xp_bar.value = xp_to_next if is_max else xp
	var progress_text: String = "Niveau max" if is_max else "%d / %d" % [xp, xp_to_next]
	xp_label.text = "Niv. %d   %s" % [PlayerState.level, progress_text]
	_refresh_points_reminder()


func _refresh_points_reminder() -> void:
	var points: int = PlayerState.get_unspent_points()
	points_reminder.text = "[C] Points à répartir : %d" % points
	points_reminder.visible = points > 0


func _on_leveled_up(new_level: int) -> void:
	if _level_up_tween != null and _level_up_tween.is_valid():
		_level_up_tween.kill()
	level_up_label.text = "Niveau %d !\n%d points à répartir" % [new_level, PlayerState.get_unspent_points()]
	level_up_panel.modulate.a = 1.0
	level_up_panel.visible = true
	_level_up_tween = create_tween()
	_level_up_tween.tween_interval(LEVEL_UP_HOLD_DURATION)
	_level_up_tween.tween_property(level_up_panel, "modulate:a", 0.0, LEVEL_UP_FADE_DURATION)
	_level_up_tween.tween_callback(level_up_panel.hide)


## Affiche les spécialisations gagnées, y compris celles reçues au chargement.
func _announce_new_sps() -> void:
	var sps: Array[SPData] = SPManager.take_unannounced_sps()
	if sps.is_empty():
		return
	if _sp_unlock_tween != null and _sp_unlock_tween.is_valid():
		_sp_unlock_tween.kill()
	var names: PackedStringArray = []
	for sp: SPData in sps:
		names.append("%s débloquée !" % sp.sp_name)
	sp_unlock_label.text = "\n".join(names) + "\n[R] Choisir | [T] Activer"
	sp_unlock_panel.modulate.a = 1.0
	sp_unlock_panel.visible = true
	_sp_unlock_tween = create_tween()
	_sp_unlock_tween.tween_interval(SP_UNLOCK_HOLD_DURATION)
	_sp_unlock_tween.tween_property(sp_unlock_panel, "modulate:a", 0.0, LEVEL_UP_FADE_DURATION)
	_sp_unlock_tween.tween_callback(sp_unlock_panel.hide)


func _on_potions_changed(_current: int, _max_val: int) -> void:
	_refresh_potion_display()


func _on_player_died() -> void:
	death_panel.visible = true


func _on_player_respawned() -> void:
	death_panel.visible = false


func _on_quest_started(quest: QuestData) -> void:
	_show_quest_progress(quest, 0, quest.required_amount)


func _on_quest_updated(quest: QuestData, current: int, required: int) -> void:
	_show_quest_progress(quest, current, required)


func _on_quest_completed(quest: QuestData) -> void:
	_show_quest_completed(quest)


func _on_sp_unlocked(_sp: SPData) -> void:
	_refresh_sp_display()


func _on_sp_toggled(_sp: SPData, _is_active: bool) -> void:
	_refresh_sp_display()
	_refresh_skill_bar()


func _on_selected_sp_changed(_sp: SPData) -> void:
	_refresh_sp_display()
	_refresh_skill_bar()


func _on_resource_changed(resource_id: String, _new_amount: int) -> void:
	if resource_id == "minerai" or resource_id == "gold":
		_refresh_gear_display()


func _on_weapon_upgraded(_new_level: int, _new_damage: int) -> void:
	_refresh_gear_display()


func _on_weapon_changed(_new_weapon: WeaponData) -> void:
	_refresh_gear_display()


func _on_armor_upgraded(_new_level: int, _new_max_hp: int) -> void:
	_refresh_gear_display()


func _on_game_saved() -> void:
	if _save_notif_tween != null and _save_notif_tween.is_valid():
		_save_notif_tween.kill()

	save_notification_label.text = "Partie sauvegardée"
	save_notification_panel.modulate.a = 1.0
	save_notification_panel.visible = true

	_save_notif_tween = create_tween()
	_save_notif_tween.tween_property(save_notification_panel, "modulate:a", 0.0, 1.5)
	_save_notif_tween.tween_callback(_hide_save_notification)


func _hide_save_notification() -> void:
	save_notification_panel.visible = false


func _on_game_loaded() -> void:
	_on_health_changed(PlayerState.current_hp, PlayerState.max_hp)
	_refresh_potion_display()
	_refresh_gear_display()
	_refresh_quest_display()
	_refresh_sp_display()
	_refresh_skill_bar()
	death_panel.visible = PlayerState.is_dead


func _connect_boss(boss_node: Node) -> void:
	if boss_node == null or not is_instance_valid(boss_node):
		return

	if boss_node.has_signal(&"boss_hp_changed"):
		var hp_callable := Callable(self, &"_on_boss_hp_changed").bind(boss_node)
		if not boss_node.is_connected(&"boss_hp_changed", hp_callable):
			boss_node.connect(&"boss_hp_changed", hp_callable)

	if boss_node.has_signal(&"boss_defeated"):
		var defeated_callable := Callable(self, &"_on_boss_defeated").bind(boss_node)
		if not boss_node.is_connected(&"boss_defeated", defeated_callable):
			boss_node.connect(&"boss_defeated", defeated_callable)

	var exit_callable := Callable(self, &"_on_boss_tree_exiting").bind(boss_node)
	if not boss_node.tree_exiting.is_connected(exit_callable):
		boss_node.tree_exiting.connect(exit_callable)


func _on_tree_node_added(node: Node) -> void:
	if node is PlayerController or node.is_in_group(&"player"):
		call_deferred(&"_connect_player")
	if node.is_in_group(&"boss") or node.has_signal(&"boss_hp_changed"):
		_connect_boss(node)


## Un boss sélectionné garde sa grande barre, avec la croix en plus.
func _on_selection_changed(health: HealthComponent) -> void:
	var boss: BaseBoss = health.get_parent() as BaseBoss if health != null else null
	target_panel.show_target(health if boss == null else null)
	boss_deselect_button.visible = boss != null
	if boss != null:
		_on_boss_hp_changed(health.current_health, health.max_health, boss.boss_name, boss)
	elif boss_panel.visible and _active_boss is BaseBoss and not (_active_boss as BaseBoss).is_in_combat():
		_on_boss_defeated(_active_boss)


func _on_deselect_pressed() -> void:
	if is_instance_valid(_player_controller):
		_player_controller.clear_selection()


func _on_boss_hp_changed(current: int, max_val: int, boss_name: String, boss_node: Node) -> void:
	_active_boss = boss_node
	boss_name_label.text = boss_name
	boss_health_bar.max_value = maxi(1, max_val)
	boss_health_bar.value = clampi(current, 0, maxi(1, max_val))
	boss_hp_label.text = "%d / %d" % [maxi(0, current), maxi(1, max_val)]
	boss_panel.visible = true


func _on_boss_defeated(boss_node: Node) -> void:
	if _active_boss == boss_node or _active_boss == null:
		_active_boss = null
		boss_panel.visible = false


func _on_boss_tree_exiting(boss_node: Node) -> void:
	if _active_boss == boss_node:
		_active_boss = null
		boss_panel.visible = false
