# weapon_data.gd
class_name WeaponData
extends ItemData

@export_group("Weapon Visuals")
@export var weapon_sprite_frames: SpriteFrames
@export var weapon_offset: Vector2 = Vector2.ZERO

@export_group("Weapon Combat")
@export var attack_cooldown: float = 0.4
@export var attack_range: float = 32.0
@export var attack_animation: StringName = &"attack"

func _init() -> void:
	category = Category.WEAPON
	max_stack = 1
