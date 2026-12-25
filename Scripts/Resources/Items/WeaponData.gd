class_name WeaponData
extends ItemData

const WeaponFramesBuilder = preload("res://Scripts/Resources/Items/WeaponFramesBuilder.gd")

@export_group("Weapon Visuals")
# Expected animation names: "Attack-down", "Attack-top", "Attack-left".
@export var weapon_frames: SpriteFrames
@export var weapon_spritesheet: Texture2D

@export_group("Weapon Combat")
@export var attack_cooldown: float = 0.35
@export var hitbox_active_time: float = 0.14

func _init() -> void:
	category = Category.WEAPON
	is_stackable = false
	max_stack = 1

func get_weapon_frames() -> SpriteFrames:
	if weapon_frames == null and weapon_spritesheet != null:
		weapon_frames = WeaponFramesBuilder.create_attack_frames(weapon_spritesheet)
	return weapon_frames
