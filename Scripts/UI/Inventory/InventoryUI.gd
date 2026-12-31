extends Control

@export var grid: GridContainer
@export var slot_scene: PackedScene
@export var item_db: Dictionary = {}

@onready var close_button: Button = $PanelContainer/VBoxContainer/CloseButton

var player: Player


func _ready() -> void:
	InventoryManager.inventory_changed.connect(refresh)
	close_button.pressed.connect(_close_inventory)
	refresh()


func set_player(new_player: Player) -> void:
	# Disconnect old inventory
	if player != null and is_instance_valid(player):
		var old_inventory = player.inventory

		if old_inventory != null:
			if old_inventory.inventory_changed.is_connected(refresh):
				old_inventory.inventory_changed.disconnect(refresh)

	# Set new player
	player = new_player

	# Connect new inventory
	if player != null and player.inventory != null:
		player.inventory.inventory_changed.connect(refresh)

	refresh()


func refresh() -> void:
	if grid == null or slot_scene == null:
		return

	_clear_slots()
	_show_player_items()
	_show_global_items()


func _clear_slots() -> void:
	for child in grid.get_children():
		child.queue_free()


func _show_player_items() -> void:
	if player == null or not is_instance_valid(player):
		return

	if player.inventory == null:
		return

	for index in range(player.inventory.slots.size()):
		var slot_data: Dictionary = player.inventory.slots[index]
		var item: ItemData = slot_data.get("item")

		if item == null:
			continue

		var quantity: int = slot_data.get("quantity", 0)
		_add_slot(item, quantity, "", index)


func _show_global_items() -> void:
	for item_id in InventoryManager.items:
		var item: ItemData = item_db.get(item_id)
		var quantity: int = InventoryManager.items[item_id]

		_add_slot(item, quantity, str(item_id))


func _add_slot(item: ItemData, quantity: int, fallback_id: String = "", inventory_slot_index: int = -1) -> void:
	var slot = slot_scene.instantiate()
	grid.add_child(slot)
	slot.setup(item, quantity, fallback_id, inventory_slot_index)
	if slot.has_signal("drag_ended"):
		slot.drag_ended.connect(_on_inventory_drag_ended)

func _on_inventory_drag_ended(slot_index: int, successful: bool) -> void:
	if successful or slot_index < 0 or player == null or not is_instance_valid(player):
		return
	player.drop_inventory_item(slot_index, player.get_global_mouse_position())


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		visible = not visible
		if not visible:
			get_viewport().gui_release_focus()
		get_viewport().set_input_as_handled()


func _close_inventory() -> void:
	visible = false
	get_viewport().gui_release_focus()
