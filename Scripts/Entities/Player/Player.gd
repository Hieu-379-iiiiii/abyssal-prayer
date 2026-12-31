class_name Player
extends Entity

const ITEM_PICKUP_SCENE: PackedScene = preload("res://Scenes/Items/pickupitem.tscn")
 
@onready var stats: StatsComponent = $StatsComponent
@onready var inventory: InventoryComponent = $InventoryComponent
@onready var movement: PlayerMovement = $PlayerMovement
@onready var camera: Camera2D = $Camera2D
@onready var attack_controller: WeaponAttackController = $WeaponAttackController
@onready var anim: PlayerAnimation = $player_animation
@export var starter_sword: WeaponData
@export var equip_starter_on_ready: bool = false
@export var weak_health_potion: ItemData
@export var weak_mana_potion: ItemData
 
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
	if SceneLoader.pending_restore_data.is_empty():
		if weak_health_potion != null:
			inventory.add_item(weak_health_potion, 3)
		if weak_mana_potion != null:
			inventory.add_item(weak_mana_potion, 3)
 
func take_damage(amount: float) -> void:
	stats.take_damage(amount)
 
func heal(amount: float) -> void:
	stats.heal(amount)


func use_consumable(item: ItemData) -> bool:
	if item == null or item.category != ItemData.Category.CONSUMABLE or stats.is_dead:
		return false
	var restores_health = item.health_restore > 0.0 and stats.current_health < stats.current_max_health
	var restores_mana = item.mana_restore > 0.0 and stats.current_mana < stats.max_mana
	if not restores_health and not restores_mana:
		return false
	var slot_index = inventory.find_item_slot(item)
	if slot_index < 0 or not inventory.remove_item(slot_index, 1):
		return false
	if restores_health:
		stats.heal(item.health_restore)
	if restores_mana:
		stats.restore_mana(item.mana_restore)
	return true

func collect_item(item: ItemData, amount: int = 1) -> int:
	if inventory == null:
		return amount
	return inventory.add_item_with_remainder(item, amount)

func drop_inventory_item(slot_index: int, world_position: Vector2) -> bool:
	if inventory == null or slot_index < 0 or slot_index >= inventory.slots.size():
		return false
	var slot: Dictionary = inventory.slots[slot_index]
	var item: ItemData = slot.get("item")
	var quantity = int(slot.get("quantity", 0))
	if item == null or quantity <= 0 or not inventory.remove_item(slot_index, quantity):
		return false

	var pickup = ITEM_PICKUP_SCENE.instantiate() as ItemPickup
	if pickup == null:
		inventory.add_item(item, quantity)
		return false
	pickup.item_data = item
	pickup.amount = quantity
	var world := get_tree().current_scene
	if world == null:
		inventory.add_item(item, quantity)
		pickup.free()
		return false
	world.add_child(pickup)
	pickup.global_position = world_position
	return true
 
func _physics_process(delta: float) -> void:
	movement.physics_update(delta)
 
 
func _process(delta: float) -> void:
	if camera == null:
		return
 
	var target_zoom = sprint_zoom if movement.is_sprinting else normal_zoom
 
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
 
