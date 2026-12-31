
extends Node

signal save_completed(slot_id: int)
signal save_failed(slot_id: int, reason: String)
signal autosave_requested(reason: String)

const SAVE_DIRECTORY = "user://saves/"
const SLOT_COUNT = 3

var active_slot: int = -1


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(SAVE_DIRECTORY)
	)


# SLOT MANAGEMENT

func get_slot_path(slot_id: int) -> String:
	return SAVE_DIRECTORY + "slot_%02d.save" % slot_id


func is_valid_slot(slot_id: int) -> bool:
	return slot_id >= 1 and slot_id <= SLOT_COUNT


func slot_exists(slot_id: int) -> bool:
	if not is_valid_slot(slot_id):
		return false

	return FileAccess.file_exists(get_slot_path(slot_id))


func delete_slot(slot_id: int) -> void:
	if not is_valid_slot(slot_id):
		return

	var path = get_slot_path(slot_id)

	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(
			ProjectSettings.globalize_path(path)
		)

	if active_slot == slot_id:
		active_slot = -1


# SAVE / LOAD

func save_slot(slot_id: int, data: Dictionary) -> bool:
	if not is_valid_slot(slot_id):
		return false

	var save_data = data.duplicate(true)

	save_data["version"] = 1
	save_data["metadata"] = save_data.get("metadata", {})
	save_data["metadata"]["last_saved"] = Time.get_unix_time_from_system()

	var file = FileAccess.open(
		get_slot_path(slot_id),
		FileAccess.WRITE
	)

	if file == null:
		save_failed.emit(slot_id, "Could not open save file.")
		return false

	file.store_var(save_data)
	file.close()

	active_slot = slot_id

	save_completed.emit(slot_id)
	return true


func build_game_data(
	scene_path_override: String = "",
	position_override: Vector2 = Vector2.INF
) -> Dictionary:
	var current_scene = get_tree().current_scene
	var player = get_tree().get_first_node_in_group("player") as Player
	var scene_path = scene_path_override
	if scene_path.is_empty() and current_scene != null:
		scene_path = current_scene.scene_file_path

	var player_position = position_override
	if player_position == Vector2.INF:
		if not scene_path_override.is_empty() and current_scene != null and scene_path_override != current_scene.scene_file_path:
			player_position = GameManager.player_global_pos
		elif player != null:
			player_position = player.global_position
		else:
			player_position = GameManager.player_global_pos

	var player_data: Dictionary = {}
	if player != null and is_instance_valid(player):
		var item_slots: Array[Dictionary] = []
		for slot in player.inventory.slots:
			var item = slot.get("item") as ItemData
			item_slots.append({
				"resource_path": item.resource_path if item != null else "",
				"quantity": int(slot.get("quantity", 0)) if item != null else 0
			})
		player_data = {
			"health": maxf(player.stats.current_health, 1.0),
			"max_health": player.stats.current_max_health,
			"stamina": player.stats.current_stamina,
			"max_stamina": player.stats.current_max_stamina,
			"mana": player.stats.current_mana,
			"max_mana": player.stats.max_mana,
			"inventory": item_slots,
			"equipped_slot": player.inventory.equipped_slot_index
		}

	return {
		"game": {
			"scene": scene_path,
			"position": player_position
		},
		"player": player_data,
		"progression": ProgressionManager.get_save_data(),
		"global_inventory": InventoryManager.get_save_data()
	}


func save_current_game(scene_path_override: String = "") -> bool:
	if not is_valid_slot(active_slot):
		return false
	return save_slot(active_slot, build_game_data(scene_path_override))


func apply_game_data(data: Dictionary, player: Player) -> void:
	ProgressionManager.load_save_data(data.get("progression", {}))
	InventoryManager.load_save_data(data.get("global_inventory", {}))
	var game_data: Dictionary = data.get("game", {})
	var saved_position: Variant = game_data.get("position", GameManager.player_global_pos)
	if saved_position is Vector2:
		GameManager.player_global_pos = saved_position
	var player_data: Dictionary = data.get("player", {})
	if player_data.is_empty():
		return

	var stats = player.stats
	stats.current_max_health = float(player_data.get("max_health", stats.current_max_health))
	stats.current_health = clampf(float(player_data.get("health", stats.current_health)), 1.0, stats.current_max_health)
	stats.current_max_stamina = float(player_data.get("max_stamina", stats.current_max_stamina))
	stats.current_stamina = clampf(float(player_data.get("stamina", stats.current_stamina)), 0.0, stats.current_max_stamina)
	stats.max_mana = float(player_data.get("max_mana", stats.max_mana))
	stats.current_mana = clampf(float(player_data.get("mana", stats.current_mana)), 0.0, stats.max_mana)
	stats.is_dead = false
	stats.health_changed.emit(stats.current_health, stats.current_max_health)
	stats.stamina_changed.emit(stats.current_stamina, stats.current_max_stamina)
	stats.mana_changed.emit(stats.current_mana, stats.max_mana)

	for index in range(player.inventory.slots.size()):
		player.inventory.slots[index] = {"item": null, "quantity": 0}
	var saved_slots: Array = player_data.get("inventory", [])
	for index in range(mini(saved_slots.size(), player.inventory.slots.size())):
		var saved_slot: Dictionary = saved_slots[index]
		var resource_path = str(saved_slot.get("resource_path", ""))
		if resource_path.is_empty() or not ResourceLoader.exists(resource_path):
			continue
		var item = ResourceLoader.load(resource_path) as ItemData
		var quantity = int(saved_slot.get("quantity", 0))
		if item != null and quantity > 0:
			player.inventory.slots[index] = {"item": item, "quantity": quantity}
	player.inventory.unequip_weapon()
	var equipped_slot = int(player_data.get("equipped_slot", -1))
	if equipped_slot >= 0 and equipped_slot < player.inventory.slots.size():
		player.inventory.equip_from_slot(equipped_slot)
	player.inventory.inventory_changed.emit()


func get_latest_slot_id() -> int:
	var latest_slot = -1
	var latest_saved = -1
	for slot_id in range(1, SLOT_COUNT + 1):
		var info = get_slot_info(slot_id)
		if info.get("exists", false) and int(info.get("last_saved", 0)) > latest_saved:
			latest_saved = int(info.get("last_saved", 0))
			latest_slot = slot_id
	return latest_slot


func load_slot(slot_id: int, set_active: bool = true) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {}

	if not slot_exists(slot_id):
		return {}

	var file = FileAccess.open(
		get_slot_path(slot_id),
		FileAccess.READ
	)

	if file == null:
		return {}

	var data = file.get_var(false)
	file.close()

	if not data is Dictionary:
		return {}

	if data.get("version", 0) != 1:
		push_error("Unsupported save file version.")
		return {}
	if set_active:
		active_slot = slot_id
	return data


# SLOT INFORMATION

func get_slot_info(slot_id: int) -> Dictionary:
	if not slot_exists(slot_id):
		return {
			"exists": false,
			"slot_id": slot_id
		}

	var data = load_slot(slot_id, false)

	if data.is_empty():
		return {
			"exists": false,
			"slot_id": slot_id
		}

	var metadata: Dictionary = data.get("metadata", {})

	return {
		"exists": true,
		"slot_id": slot_id,
		"slot_name": metadata.get("slot_name", "Save Slot"),
		"last_saved": metadata.get("last_saved", 0),
		"playtime": metadata.get("playtime", 0.0),
		"scene": data.get("game", {}).get("scene", "")
	}


func get_all_slots() -> Array:
	var slots: Array = []

	for i in range(1, SLOT_COUNT + 1):
		slots.append(get_slot_info(i))

	return slots


# --------------------------------------------------
# AUTOSAVE REQUEST
# --------------------------------------------------

func request_autosave(reason: String = "Automatic Save") -> void:
	if active_slot == -1:
		return

	autosave_requested.emit(reason)
