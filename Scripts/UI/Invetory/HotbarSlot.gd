class_name HotbarSlot
extends PanelContainer

signal slot_clicked(index: int)
signal item_dropped(from_inventory_slot: Control, to_hotbar_index: int)
signal hotbar_swapped(from_index: int, to_index: int)

@export var slot_index: int = 0

@onready var icon_rect: TextureRect = $Icon
@onready var key_label: Label = $KeyLabel
@onready var equipped_frame: Panel = $EquippedFrame # Highlight border / indicator
@onready var count_label: Label = $CountLabel

var item: ItemData = null

func _ready() -> void:
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if key_label != null:
		key_label.text = str(slot_index + 1)
	set_equipped(false)
	set_item(null)

func set_item(new_item: ItemData) -> void:
	item = new_item
	if icon_rect != null:
		icon_rect.texture = item.icon if (item != null and "icon" in item) else null
		icon_rect.visible = icon_rect.texture != null
	tooltip_text = item.display_name if (item != null and "display_name" in item) else ""

func set_equipped(is_equipped: bool) -> void:
	if equipped_frame != null:
		equipped_frame.visible = is_equipped
	modulate = Color(1.15, 1.15, 1.0, 1.0) if is_equipped else Color.WHITE

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		slot_clicked.emit(slot_index)

# --- Drag Source (drag within hotbar) ---
func _get_drag_data(_at_position: Vector2) -> Variant:
	if item == null:
		return null
	var preview := TextureRect.new()
	preview.texture = icon_rect.texture if icon_rect != null else null
	preview.custom_minimum_size = Vector2(40, 40)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	set_drag_preview(preview)
	return {
		"source": "hotbar",
		"index": slot_index,
		"item": item,
	}

# --- Drop Target (accepts from Inventory OR Hotbar) ---
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var source := String(data.get("source", ""))
	var dragged_item: ItemData = data.get("item", null) as ItemData
	if dragged_item == null:
		return false
	return source == "inventory" or source == "hotbar"

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var source := String(data.get("source", ""))
	if source == "inventory":
		var inv_slot: Control = data.get("slot_node", null) as Control
		item_dropped.emit(inv_slot, slot_index)
	elif source == "hotbar":
		var from_idx := int(data.get("index", -1))
		if from_idx != -1 and from_idx != slot_index:
			hotbar_swapped.emit(from_idx, slot_index)

func set_slot_data(new_item: ItemData, count: int) -> void:
	set_item(new_item)
	if count_label != null:
		var show_count := new_item != null and count > 1
		count_label.text = str(count) if show_count else ""
		count_label.visible = show_count
