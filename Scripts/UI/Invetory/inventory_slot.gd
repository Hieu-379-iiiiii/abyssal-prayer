extends Button

signal slot_clicked(item_id: String)

@onready var icon_rect: TextureRect = $MarginContainer/Icon
@onready var count_label: Label = $CountLabel
var item: ItemData = null
var item_id: String = ""

func _ready() -> void:
	pressed.connect(func(): slot_clicked.emit(item_id))

func setup(data: ItemData, qty: int) -> void:
	if data == null:
		return
	item_id = data.id
	icon_rect.texture = data.icon
	count_label.text = str(qty)
	count_label.visible = qty > 1
	print("setup");

func _get_drag_data(_at_position: Vector2) -> Variant:
	if item == null:
		return null
	var preview := TextureRect.new()
	preview.texture = item.icon if "icon" in item else null
	preview.custom_minimum_size = Vector2(40, 40)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	set_drag_preview(preview)
	return {
		"source": "inventory",
		"slot_node": self,
		"item": item,
	}
