class_name InventoryComponent
extends Node

signal inventory_changed
signal equipment_changed(weapon: WeaponData)

@export var inventory_size: int = 20

var slots: Array[Dictionary] = []
var equipped_weapon: WeaponData = null
var equipped_slot_index: int = -1

func _ready() -> void:
	slots.resize(maxi(inventory_size, 0))
	for i in range(slots.size()):
		slots[i] = {"item": null, "quantity": 0}

func add_item(item: ItemData, amount: int = 1) -> bool:
	if item == null or amount <= 0:
		return false
	return add_item_with_remainder(item, amount) == 0

func add_item_with_remainder(item: ItemData, amount: int = 1) -> int:
	if item == null or amount <= 0:
		return maxi(amount, 0)

	var can_stack = is_stackable_item(item)
	var stack_limit = get_item_stack_limit(item)
	var original_amount := amount

	if can_stack:
		for slot in slots:
			if slot["item"] == item:
				var available: int = stack_limit - int(slot["quantity"])
				if available > 0:
					var added: int = mini(amount, available)
					slot["quantity"] = int(slot["quantity"]) + added
					amount -= added
					if amount <= 0:
						inventory_changed.emit()
						return 0

	var added_any = false
	for slot in slots:
		if slot["item"] == null:
			var added: int = mini(amount, stack_limit)
			slot["item"] = item
			slot["quantity"] = added
			amount -= added
			added_any = true
			if amount <= 0:
				inventory_changed.emit()
				return 0

	if added_any or amount != original_amount:
		inventory_changed.emit()
	return amount

func remove_item(slot_index: int, amount: int = 1) -> bool:
	if slot_index < 0 or slot_index >= slots.size():
		return false
	var slot = slots[slot_index]
	if slot["item"] == null or amount <= 0:
		return false
	if slot["quantity"] < amount:
		return false
	slot["quantity"] = int(slot["quantity"]) - amount
	if slot["quantity"] <= 0:
		slot["item"] = null
		slot["quantity"] = 0
		if equipped_slot_index == slot_index:
			unequip_weapon()

	inventory_changed.emit()
	return true

func equip_from_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= slots.size():
		return
	var item: ItemData = slots[slot_index]["item"]
	if item is WeaponData:
		if equipped_slot_index == slot_index:
			unequip_weapon()
		else:
			equipped_weapon = item as WeaponData
			equipped_slot_index = slot_index
			equipment_changed.emit(equipped_weapon)

func unequip_weapon() -> void:
	if equipped_weapon == null and equipped_slot_index == -1:
		return
	equipped_weapon = null
	equipped_slot_index = -1
	equipment_changed.emit(null)

func is_stackable_item(item: ItemData) -> bool:
	if item == null:
		return false
	if item is WeaponData or item.category in [ItemData.Category.MAGIC_FOCUS, ItemData.Category.QUEST]:
		return false
	return item.is_stackable and item.max_stack > 1

func get_item_stack_limit(item: ItemData) -> int:
	if not is_stackable_item(item):
		return 1
	return maxi(item.max_stack, 1)

func find_item_slot(item: ItemData) -> int:
	if item == null:
		return -1
	for i in range(slots.size()):
		if slots[i]["item"] == item:
			return i
	return -1

func has_item(item: ItemData) -> bool:
	return get_item_count(item) > 0

func get_item_count(item: ItemData) -> int:
	if item == null:
		return 0
	var total = 0
	for slot in slots:
		if slot["item"] == item:
			total += int(slot["quantity"])
	return total

func equip_item(item: ItemData) -> bool:
	if not item is WeaponData:
		return false
	var idx = find_item_slot(item)
	if idx == -1:
		return false
	if equipped_weapon == item and equipped_slot_index == idx:
		return true
	equipped_weapon = item as WeaponData
	equipped_slot_index = idx
	equipment_changed.emit(equipped_weapon)
	return true
