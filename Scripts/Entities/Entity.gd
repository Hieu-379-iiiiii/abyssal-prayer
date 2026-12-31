class_name Entity
extends CharacterBody2D

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal died

@export_group("Health")
@export var max_health: float = 100.0

@export_group("Stamina")
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 10.0

@export_group("Movement")
@export var move_speed: float = 300.0

@export_group("Item Drop")
@export var drop_item: ItemData
@export var drop_amount: int = 1
@export_range(0.0, 1.0) var drop_chance: float = 1.0
@export var pickup_scene: PackedScene = preload("res://Scenes/Items/pickupitem.tscn")

var current_health: float
var current_stamina: float

var movement_direction: Vector2 = Vector2.ZERO

var is_dead: bool = false


func _ready() -> void:
	current_health = max_health
	current_stamina = max_stamina

	health_changed.emit(current_health, max_health)
	stamina_changed.emit(current_stamina, max_stamina)


func _physics_process(delta: float) -> void:
	regenerate_stamina(delta)

	velocity = movement_direction * move_speed
	move_and_slide()

func take_damage(amount: float) -> void:
	if is_dead or amount <= 0:
		return

	current_health = maxf(current_health - amount, 0.0)
	health_changed.emit(current_health, max_health)

	if current_health <= 0:
		die()


func heal(amount: float) -> void:
	if is_dead or amount <= 0:
		return

	current_health = minf(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)

func consume_stamina(amount: float) -> bool:
	if amount <= 0:
		return true

	if current_stamina < amount:
		return false

	current_stamina -= amount
	stamina_changed.emit(current_stamina, max_stamina)

	return true


func regenerate_stamina(delta: float) -> void:
	if current_stamina >= max_stamina:
		return

	current_stamina = minf(
		current_stamina + stamina_regen * delta,
		max_stamina
	)

	stamina_changed.emit(current_stamina, max_stamina)


func die() -> void:
	if is_dead:
		return

	is_dead = true
	velocity = Vector2.ZERO
	movement_direction = Vector2.ZERO
	_spawn_item_drop()

	died.emit()

	set_physics_process(false)

func _spawn_item_drop() -> void:
	var chance := clampf(drop_chance, 0.0, 1.0)
	if drop_item == null or drop_amount <= 0 or chance <= 0.0 or randf() > chance:
		return
	if pickup_scene == null:
		push_warning("Entity has a drop item but no pickup scene is assigned.")
		return

	var pickup := pickup_scene.instantiate() as ItemPickup
	if pickup == null:
		return
	pickup.item_data = drop_item
	pickup.amount = drop_amount
	var world := get_tree().current_scene
	if world == null:
		world = get_parent()
	if world == null:
		pickup.free()
		return
	world.add_child(pickup)
	pickup.global_position = global_position
