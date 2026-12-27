class_name SlimeAnimationComponent
extends Node

signal attack_finished(anim_name: StringName)

@export var sprite_path: NodePath = ^"../AnimatedSprite2D"
@export var hitbox_path: NodePath = ^"../AttackHitbox"
@export var dead_hold_last_frame: bool = true

@onready var sprite: AnimatedSprite2D =$"../AnimatedSprite2D"
@onready var attack_hitbox: Node2D = get_node_or_null(hitbox_path) as Node2D

var facing_sign: int = 1 # 1 = right, -1 = left
var _is_playing_attack: bool = false
var _locked_by_hurt: bool = false
var _is_dead: bool = false

func _ready() -> void:
	if sprite != null and not sprite.animation_finished.is_connected(_on_animation_finished):
		sprite.animation_finished.connect(_on_animation_finished)

func set_facing_from_vector(dir: Vector2, deadzone: float = 0.05) -> void:
	if _is_dead or absf(dir.x) <= deadzone:
		return
	set_facing_sign(-1 if dir.x < 0.0 else 1)

func set_facing_sign(sign_dir: int) -> void:
	if _is_dead:
		return
	facing_sign = -1 if sign_dir < 0 else 1
	if sprite != null:
		sprite.flip_h = (facing_sign < 0)
	if attack_hitbox != null:
		attack_hitbox.scale.x = float(facing_sign)

func play_idle() -> void:
	if _is_dead or _locked_by_hurt or _is_playing_attack:
		return
	_play_if_needed(&"Idle", true)

func play_jump() -> void:
	if _is_dead or _locked_by_hurt or _is_playing_attack:
		return
	_play_if_needed(&"Jump", true)

func play_attack(anim_name: StringName) -> void:
	if _is_dead or sprite == null:
		return
	_locked_by_hurt = false
	_is_playing_attack = true
	sprite.flip_h = (facing_sign < 0)
	if attack_hitbox != null:
		attack_hitbox.scale.x = float(facing_sign)
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim_name):
		sprite.sprite_frames.set_animation_loop(anim_name, false)
		sprite.play(anim_name)
	else:
		_is_playing_attack = false
		attack_finished.emit(anim_name)

func play_hurt(duration: float = 0.22) -> void:
	if _is_dead or sprite == null:
		return
	_is_playing_attack = false
	_locked_by_hurt = true
	_play_if_needed(&"Hurt", false)
	await get_tree().create_timer(maxf(duration, 0.05)).timeout
	if not _is_dead:
		_locked_by_hurt = false

func play_dead() -> void:
	if _is_dead:
		return
	_is_dead = true
	_is_playing_attack = false
	_locked_by_hurt = false
	if sprite == null:
		return
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"Dead"):
		sprite.sprite_frames.set_animation_loop(&"Dead", false)
		sprite.play(&"Dead")
		if dead_hold_last_frame:
			await sprite.animation_finished
			if sprite != null and is_instance_valid(sprite) and sprite.sprite_frames != null:
				var frames := sprite.sprite_frames
				var last_idx := maxi(frames.get_frame_count(&"Dead") - 1, 0)
				sprite.pause()
				sprite.frame = last_idx

func is_busy_with_action() -> bool:
	return _is_dead or _locked_by_hurt or _is_playing_attack

func _play_if_needed(anim_name: StringName, loop_mode: bool) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	sprite.sprite_frames.set_animation_loop(anim_name, loop_mode)
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)

func _on_animation_finished() -> void:
	if sprite == null:
		return
	var anim := sprite.animation
	if _is_playing_attack and anim.begins_with("Attack_"):
		_is_playing_attack = false
		attack_finished.emit(anim)
