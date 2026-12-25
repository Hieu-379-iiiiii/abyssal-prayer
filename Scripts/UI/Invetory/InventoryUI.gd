extends Control

@export var grid: GridContainer
@export var slot_scene: PackedScene
@export var item_db: Dictionary = {} 

var _player: Player

func _ready() -> void:
	InventoryManager.inventory_changed.connect(refresh)
	refresh()

func set_player(player_node: Player) -> void:
	if _player != null and is_instance_valid(_player) and _player.inventory != null:
		if _player.inventory.inventory_changed.is_connected(refresh):
			_player.inventory.inventory_changed.disconnect(refresh)
	_player = player_node
	if _player != null and _player.inventory != null:
		if not _player.inventory.inventory_changed.is_connected(refresh):
			_player.inventory.inventory_changed.connect(refresh)
	refresh()

func refresh() -> void:
	if grid == null or slot_scene == null:
		return
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	if _player != null and is_instance_valid(_player) and _player.inventory != null:
		for slot_data in _player.inventory.slots:
			var item: ItemData = slot_data.get("item") as ItemData
			if item != null:
				_add_slot(item, int(slot_data.get("quantity", 0)))
	for item_id in InventoryManager.items:
		var data: ItemData = item_db.get(item_id) as ItemData
		_add_slot(data, int(InventoryManager.items[item_id]), str(item_id))

func _add_slot(data: ItemData, quantity: int, fallback_id: String = "") -> void:
	var slot = slot_scene.instantiate()
	grid.add_child(slot)
	slot.setup(data, quantity, fallback_id)
		
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		visible = !visible
		get_viewport().set_input_as_handled()
