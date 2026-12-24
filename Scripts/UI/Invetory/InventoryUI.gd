extends Control

@export var grid: GridContainer
@export var slot_scene: PackedScene
@export var item_db: Dictionary = {} 

func _ready() -> void:
	InventoryManager.inventory_changed.connect(refresh)
	refresh()

func refresh() -> void:
	for child in grid.get_children():
		child.queue_free()
	for item_id in InventoryManager.items:
		var slot = slot_scene.instantiate()
		var qty = InventoryManager.items[item_id]
		slot.setup(item_db.get(item_id), qty)
		grid.add_child(slot)
		
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		visible = !visible
		get_viewport().set_input_as_handled()
