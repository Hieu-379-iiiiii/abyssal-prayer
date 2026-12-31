class_name ItemPickup
extends Area2D

@export var item_data: ItemData
@export var amount: int = 1
@export var magnet_radius: float = 48.0
@export var magnet_speed: float = 180.0

@onready var sprite: Sprite2D = $Icon

var base_y: float = 0.0
var bob_time: float = 0.0
var target_player: Node2D = null

func _ready() -> void:
	if item_data and item_data.icon:
		sprite.texture = item_data.icon
	base_y = sprite.position.y
	bob_time = randf() * TAU
	target_player = get_tree().get_first_node_in_group("player") as Node2D
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	bob_time += delta * 4.0
	sprite.position.y = base_y + sin(bob_time) * 3.0

	if target_player:
		var dist := global_position.distance_to(target_player.global_position)
		if dist < magnet_radius:
			global_position = global_position.move_toward(
				target_player.global_position,
				magnet_speed * delta
			)

func _on_body_entered(body: Node2D) -> void:
	if item_data == null or not body.is_in_group("player"):
		return

	if body.has_method("collect_item"):
		var leftover: int = body.collect_item(item_data, amount)
		if leftover <= 0:
			queue_free()
		else:
			amount = leftover
