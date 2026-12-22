## Charge tous les scripts, scènes et ressources du projet, puis instancie chaque scène.
## Vérifie aussi que GameData est actif et que son catalogue est complet.
## Usage : godot --headless --path . --script res://tools/check_project.gd
## Code de sortie : 0 si tout est valide, 1 sinon.
extends SceneTree

const EXTENSIONS: PackedStringArray = ["gd", "tscn", "tres", "res"]

var _failures: int = 0
var _checked: int = 0


func _initialize() -> void:
	# Laisse les autoloads s'initialiser avant de charger les scripts qui en dépendent.
	await process_frame
	_check_folder("res://")
	_check_catalogue()
	print("[check_project] %d fichiers vérifiés, %d échec(s)." % [_checked, _failures])
	quit(1 if _failures > 0 or _checked == 0 else 0)


func _check_folder(folder: String) -> void:
	for sub: String in DirAccess.get_directories_at(folder):
		if not sub.begins_with(".") and sub != "builds":
			_check_folder(folder.path_join(sub))
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in EXTENSIONS:
			_check_file(folder.path_join(file))


func _check_file(path: String) -> void:
	_checked += 1
	var res: Resource = load(path)
	if res == null:
		_fail(path, "chargement impossible")
	elif res is GDScript and not (res as GDScript).can_instantiate():
		_fail(path, "erreur de compilation")
	elif res is PackedScene:
		var node: Node = (res as PackedScene).instantiate()
		if node == null:
			_fail(path, "instanciation impossible")
		else:
			node.free()


## Chaque arme et chaque quête du dossier data/ doit être enregistrée dans GameData.
func _check_catalogue() -> void:
	var game_data: Node = root.get_node_or_null("GameData")
	if game_data == null:
		_fail("project.godot", "autoload GameData absent")
		return
	_check_registered("res://data/weapons", game_data.call(&"get_all_weapons"))
	_check_registered("res://data/quests", game_data.call(&"get_all_quests"))


func _check_registered(folder: String, registered: Array) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == "tres":
			var path: String = folder.path_join(file)
			if not registered.has(load(path)):
				_fail(path, "absent du catalogue GameData")


func _fail(path: String, reason: String) -> void:
	_failures += 1
	printerr("[check_project] ÉCHEC %s : %s" % [path, reason])
