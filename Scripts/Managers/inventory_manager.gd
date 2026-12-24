extends Node

signal inventory_changed

var items: Dictionary = {} # { "iron_ore": 3, "rusty_sword": 1 }
var equipped_weapon_id: String = ""
var equipped_magic_id: String = ""

func add_item(item_id: String, amount: int = 1) -> void:
	if item_id.is_empty() or amount <= 0:
		return
	items[item_id] = items.get(item_id, 0) + amount
	inventory_changed.emit()

func remove_item(item_id: String, amount: int = 1) -> bool:
	if not has_item(item_id, amount):
		return false
	items[item_id] -= amount
	if items[item_id] <= 0:
		items.erase(item_id)
	inventory_changed.emit()
	return true

func get_count(item_id: String) -> int:
	return items.get(item_id, 0)

func has_item(item_id: String, amount: int = 1) -> bool:
	return get_count(item_id) >= amount

func get_save_data() -> Dictionary:
	return {
		"items": items.duplicate(),
		"equipped_weapon_id": equipped_weapon_id,
		"equipped_magic_id": equipped_magic_id,
	}

func load_save_data(data: Dictionary) -> void:
	items = data.get("items", {}).duplicate()
	equipped_weapon_id = data.get("equipped_weapon_id", "")
	equipped_magic_id = data.get("equipped_magic_id", "")
	inventory_changed.emit()
