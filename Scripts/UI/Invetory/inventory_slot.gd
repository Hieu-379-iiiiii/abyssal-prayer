extends Button

signal slot_clicked(item_id: String)

@onready var icon_rect: TextureRect = $MarginContainer/Icon
@onready var count_label: Label = $CountLabel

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
