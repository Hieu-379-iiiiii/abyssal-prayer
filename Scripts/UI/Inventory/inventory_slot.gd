extends Button

signal slot_clicked(item_id: String)
signal drag_ended(slot_index: int, successful: bool)

@onready var icon_rect: TextureRect = $MarginContainer/Icon
@onready var count_label: Label = $CountLabel
var item: ItemData = null
var item_id: String = ""
var inventory_slot_index: int = -1

func _ready() -> void:
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pressed.connect(func(): slot_clicked.emit(item_id))

func setup(data: ItemData, qty: int, fallback_id: String = "", slot_index: int = -1) -> void:
	item = data
	item_id = data.id if data != null else fallback_id
	inventory_slot_index = slot_index
	icon_rect.texture = data.icon if data != null else null
	icon_rect.visible = icon_rect.texture != null
	count_label.text = str(qty)
	count_label.visible = qty > 1
	tooltip_text = data.display_name if data != null else item_id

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

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		drag_ended.emit(inventory_slot_index, get_viewport().gui_is_drag_successful())
