class_name PlayerAnimation
extends Node
 
signal attack_animation_finished
signal death_animation_finished
 
@export var player: Player
@export var sprite: AnimatedSprite2D
 
@export_group("Animation")
@export var sprint_animation_speed: float = 2.0
 
var _last_dir_suffix: String = "down"
var _is_attacking: bool = false
var _death_animation_complete: bool = false
 
func _ready() -> void:
	print("after error")
	if player == null:
		player = get_parent() as Player
	if sprite != null:
		sprite.animation_finished.connect(_on_sprite_animation_finished)
		
 
func get_facing_suffix() -> String:
	return _last_dir_suffix
 
func is_facing_flipped() -> bool:
	return sprite != null and sprite.flip_h
 
func has_attack_animation(dir: Vector2) -> bool:
	if sprite == null or sprite.sprite_frames == null:
		return false
	var suffix = _suffix_for_direction(dir)
	return sprite.sprite_frames.has_animation("Attack-%s" % suffix) or sprite.sprite_frames.has_animation("Attack")
 
func play_attack(dir: Vector2) -> bool:
	if sprite == null or sprite.sprite_frames == null:
		attack_animation_finished.emit()
		return false
 
	_update_facing(dir)
	var anim_name = "Attack-%s" % _last_dir_suffix
	if not sprite.sprite_frames.has_animation(anim_name) and sprite.sprite_frames.has_animation("Attack"):
		anim_name = "Attack"
	elif not sprite.sprite_frames.has_animation(anim_name):
		_is_attacking = false
		attack_animation_finished.emit()
		return false
 
	_is_attacking = true
	sprite.speed_scale = 1.0
	sprite.sprite_frames.set_animation_loop(anim_name, false)
	sprite.play(anim_name)
	return true
 
func _process(_delta: float) -> void:
	if player == null or sprite == null or sprite.sprite_frames == null:
		return
 
	if player.stats.is_dead:
		_is_attacking = false
		if _death_animation_complete:
			return
	elif _is_attacking:
		return
 
	var state_prefix = "Idle"
	if player.stats.is_dead:
		var death_animation := "Die"
		if not sprite.sprite_frames.has_animation(death_animation):
			death_animation = "Die-%s" % _last_dir_suffix
		if sprite.sprite_frames.has_animation(death_animation):
			if sprite.animation != death_animation:
				sprite.sprite_frames.set_animation_loop(death_animation, false)
				sprite.play(death_animation)
			elif not sprite.is_playing():
				return
		else:
			sprite.stop()
		return
	elif player.movement.is_dashing:
		state_prefix = "Dash"
	elif player.velocity.length() > 1.0:
		state_prefix = "Walk"
 
	_update_facing(player.movement.facing_direction)
 
	var anim_name = "%s-%s" % [state_prefix, _last_dir_suffix]
	if sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name or not sprite.is_playing():
			sprite.play(anim_name)
	elif sprite.sprite_frames.has_animation(state_prefix):
		if sprite.animation != state_prefix or not sprite.is_playing():
			sprite.play(state_prefix)
	if state_prefix == "Walk" and player.movement.is_sprinting:
		sprite.speed_scale = sprint_animation_speed
	else:
		sprite.speed_scale = 1.0
 
func _update_facing(dir: Vector2) -> void:
	if dir == Vector2.ZERO or sprite == null:
		return
 
	if abs(dir.x) >= abs(dir.y):
		_last_dir_suffix = "left"
		sprite.flip_h = dir.x > 0.0
	else:
		sprite.flip_h = false
		_last_dir_suffix = "down" if dir.y >= 0.0 else "top"
 
func _suffix_for_direction(dir: Vector2) -> String:
	if dir == Vector2.ZERO:
		return _last_dir_suffix
	if abs(dir.x) >= abs(dir.y):
		return "left"
	return "down" if dir.y >= 0.0 else "top"
 
func _on_sprite_animation_finished() -> void:
	if String(sprite.animation).begins_with("Die"):
		_death_animation_complete = true
		death_animation_finished.emit()
		return
	if not _is_attacking:
		return
	var anim = String(sprite.animation)
	if anim.begins_with("Attack"):
		_is_attacking = false
		attack_animation_finished.emit()
 
