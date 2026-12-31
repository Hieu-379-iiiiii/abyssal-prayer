class_name HotbarHUD
extends Control

@export var slot_count: int = 6
@export var slot_scene: PackedScene # Scene with HotbarSlot.gd

@onready var slots_container: HBoxContainer = $MarginContainer/HBoxContainer
#@onready var equipped_indicator_label: Label = $EquippedBanner/Label # Constant HUD readout

var _player: Player = null
var _slots: Array[HotbarSlot] = []
var _hotbar_items: Array[ItemData] = []
var _selected_index: int = 0

func _ready() -> void:
	slot_count = maxi(slot_count, 1)
	_hotbar_items.resize(slot_count)
	_build_slots()
	_refresh_ui()

func set_player(player_node: Player) -> void:
	_player = player_node
	if _player != null and _player.inventory != null:
		if _player.inventory.has_signal("inventory_changed"):
			if not _player.inventory.inventory_changed.is_connected(_on_inventory_changed):
				_player.inventory.inventory_changed.connect(_on_inventory_changed)
		if _player.inventory.has_signal("equipment_changed"):
			if not _player.inventory.equipment_changed.is_connected(_on_equipment_changed):
				_player.inventory.equipment_changed.connect(_on_equipment_changed)
		# Populate empty quick slots from the first inventory slots.
		for inventory_slot in _player.inventory.slots:
			var item := inventory_slot.get("item") as ItemData
			if item == null or _hotbar_items.has(item):
				continue
			var empty_slot := _hotbar_items.find(null)
			if empty_slot == -1:
				break
			_hotbar_items[empty_slot] = item
		if _player.inventory.equipped_weapon != null:
			var equipped_index := _hotbar_items.find(_player.inventory.equipped_weapon)
			if equipped_index >= 0:
				_selected_index = equipped_index
				_equip_selected_slot()
	_refresh_ui()

func _build_slots() -> void:
	for child in slots_container.get_children():
		child.queue_free()
	_slots.clear()

	for i in range(slot_count):
		var slot = slot_scene.instantiate() as HotbarSlot
		slot.slot_index = i
		slot.slot_clicked.connect(_on_slot_clicked)
		slot.item_dropped.connect(_on_item_dropped_from_inventory)
		slot.hotbar_swapped.connect(_on_hotbar_swapped)
		slots_container.add_child(slot)
		_slots.append(slot)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Q:
			_use_selected_item()
			get_viewport().set_input_as_handled()
			return
		var num = event.keycode - KEY_1
		if num >= 0 and num < _slots.size():
			_select_slot(num)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if _slots.is_empty():
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_select_slot((_selected_index - 1 + _slots.size()) % _slots.size())
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_select_slot((_selected_index + 1) % _slots.size())
			get_viewport().set_input_as_handled()

func _on_slot_clicked(index: int) -> void:
	_select_slot(index)

func _select_slot(index: int) -> void:
	if _slots.is_empty():
		return
	_selected_index = clampi(index, 0, _slots.size() - 1)
	_equip_selected_slot()
	_refresh_ui()

func _equip_selected_slot() -> void:
	if _player == null or _player.inventory == null:
		return
	var chosen = _hotbar_items[_selected_index]
	if chosen is WeaponData:
		_player.inventory.equip_item(chosen)
	else:
		if _player.inventory.has_method("unequip_weapon"):
			_player.inventory.unequip_weapon()


func _use_selected_item() -> void:
	if _player == null or _player.inventory == null:
		return
	var item := _hotbar_items[_selected_index]
	if item != null and item.category == ItemData.Category.CONSUMABLE:
		_player.use_consumable(item)

func _on_item_dropped_from_inventory(inv_slot: Control, to_hotbar_index: int) -> void:
	if inv_slot == null or not ("item" in inv_slot):
		return
	var dropped_item = inv_slot.item as ItemData
	if dropped_item == null:
		return

	# Optional: remove from other hotbar slot if already placed so there are no duplicates
	var existing_idx = _hotbar_items.find(dropped_item)
	if existing_idx != -1:
		_hotbar_items[existing_idx] = null

	_hotbar_items[to_hotbar_index] = dropped_item
	if to_hotbar_index == _selected_index:
		_equip_selected_slot()
	_refresh_ui()

func _on_hotbar_swapped(from_index: int, to_index: int) -> void:
	var tmp = _hotbar_items[from_index]
	_hotbar_items[from_index] = _hotbar_items[to_index]
	_hotbar_items[to_index] = tmp
	if _selected_index == from_index or _selected_index == to_index:
		_equip_selected_slot()
	_refresh_ui()

func _on_inventory_changed() -> void:
	# Clear hotbar references if an item was dropped/consumed from inventory
	var selected_item_removed = false
	if _player != null and _player.inventory != null and _player.inventory.has_method("has_item"):
		for i in range(_hotbar_items.size()):
			var it = _hotbar_items[i]
			if it != null and not _player.inventory.has_item(it):
				_hotbar_items[i] = null
				selected_item_removed = selected_item_removed or i == _selected_index
	if selected_item_removed:
		_equip_selected_slot()
	_refresh_ui()

func _on_equipment_changed(_weapon: WeaponData) -> void:
	_refresh_ui()
	
	
func _refresh_ui() -> void:
	var equipped_weapon: WeaponData = null
	if _player != null and _player.inventory != null:
		equipped_weapon = _player.inventory.equipped_weapon

	for i in range(_slots.size()):
		var slot_item = _hotbar_items[i]
		var count = 0
		if slot_item != null and _player != null and _player.inventory != null:
			if _player.inventory.has_method("get_item_count"):
				count = int(_player.inventory.get_item_count(slot_item))
			else:
				count = 1

		_slots[i].set_slot_data(slot_item, count)
		var is_active = i == _selected_index
		_slots[i].set_equipped(is_active)
