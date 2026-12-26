class_name Player
extends Entity
 
@onready var stats: StatsComponent = $StatsComponent
@onready var inventory: InventoryComponent = $InventoryComponent
@onready var movement: PlayerMovement = $PlayerMovement
@onready var camera: Camera2D = $Camera2D
@onready var attack_controller: WeaponAttackController = $WeaponAttackController
@onready var anim: PlayerAnimation = $player_animation
@export var starter_sword: WeaponData
@export var equip_starter_on_ready: bool = false
 
@export_group("Camera")
@export var normal_zoom: Vector2 = Vector2(1.0, 1.0)
@export var sprint_zoom: Vector2 = Vector2(1.12, 1.12)
@export var zoom_transition_speed: float = 5.0
 
func _ready() -> void:
	super._ready()
	# StatsComponent owns health; when it hits 0, run Entity's death logic
	stats.died.connect(die)
	if starter_sword != null:
		inventory.add_item(starter_sword, 1)
		if equip_starter_on_ready:
			inventory.equip_item(starter_sword)
 
func take_damage(amount: float) -> void:
	stats.take_damage(amount)
 
func heal(amount: float) -> void:
	stats.heal(amount)
 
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
 
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		attack_controller.try_attack(movement.facing_direction)
	
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		if starter_sword == null:
			return
		if inventory.equipped_weapon == starter_sword:
			inventory.unequip_weapon()
			print("Unequipped -> empty-handed")
		else:
			inventory.equip_item(starter_sword)
			print("Equipped -> ", starter_sword.display_name)
 
