class_name Player
extends Entity

@onready var stats: StatsComponent = $StatsComponent
@onready var inventory: InventoryComponent = $InventoryComponent
@onready var movement: PlayerMovement = $PlayerMovement
@onready var camera: Camera2D = $Camera2D

@export_group("Camera")
@export var normal_zoom: Vector2 = Vector2(1.0, 1.0)
@export var sprint_zoom: Vector2 = Vector2(1.12, 1.12)
@export var zoom_transition_speed: float = 5.0


func _physics_process(delta: float) -> void:
	movement.physics_update(delta)


func _process(delta: float) -> void:
	if camera == null:
		return

	var target_zoom := sprint_zoom if movement.is_sprinting else normal_zoom

	camera.zoom = camera.zoom.lerp(
		target_zoom,
		1.0 - exp(-zoom_transition_speed * delta)
	)
