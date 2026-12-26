extends Control

@export var grid: GridContainer
@export var slot_scene: PackedScene
@export var item_db: Dictionary = {}

var player: Player


func _ready() -> void:
	InventoryManager.inventory_changed.connect(refresh)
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

	for slot_data in player.inventory.slots:
		var item: ItemData = slot_data.get("item")

		if item == null:
			continue

		var quantity: int = slot_data.get("quantity", 0)
		_add_slot(item, quantity)


func _show_global_items() -> void:
	for item_id in InventoryManager.items:
		var item: ItemData = item_db.get(item_id)
		var quantity: int = InventoryManager.items[item_id]

		_add_slot(item, quantity, str(item_id))


func _add_slot(item: ItemData, quantity: int, fallback_id: String = "") -> void:
	var slot = slot_scene.instantiate()
	grid.add_child(slot)
	slot.setup(item, quantity, fallback_id)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		visible = not visible
		get_viewport().set_input_as_handled()
