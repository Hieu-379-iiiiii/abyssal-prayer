class_name WeaponAttackController
extends Node2D

@export var player: Player
@export var anim_controller: PlayerAnimation
@export var weapon_sprite: AnimatedSprite2D
@export var hitbox: Area2D
@export var hitbox_shape: CollisionShape2D

@export var unarmed_damage: int = 5
@export var unarmed_cooldown: float = 0.30
@export var unarmed_duration: float = 0.18

@export var hitbox_clearance: float = 8.0
@export var hitbox_forward_axis_is_y: bool = true

@export var flip_offset_x: float = 0.0

var _is_attacking: bool = false
var _cooldown_timer: float = 0.0
var _hit_targets: Dictionary = {}
var _attack_serial: int = 0
var _body_animation_pending: bool = false
var _swing_damage: int = 0

func _ready() -> void:
	if weapon_sprite != null:
		weapon_sprite.visible = false
		weapon_sprite.animation_finished.connect(_on_weapon_anim_finished)
	if hitbox_shape != null:
		hitbox_shape.disabled = true
	if hitbox != null:
		hitbox.body_entered.connect(_on_hitbox_body_entered)
	if anim_controller != null:
		anim_controller.attack_animation_finished.connect(_on_body_attack_finished)

func _process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta

func _to_cardinal_4(dir: Vector2) -> Vector2:
	if dir == Vector2.ZERO:
		return Vector2.DOWN
	if absf(dir.x) >= absf(dir.y):
		return Vector2.RIGHT if dir.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if dir.y > 0.0 else Vector2.UP

func try_attack(aim_dir: Vector2) -> void:
	if _is_attacking or _cooldown_timer > 0.0:
		return
	if player == null or player.stats.is_dead:
		return

	_is_attacking = true
	_attack_serial += 1
	var serial = _attack_serial
	_hit_targets.clear()

	var dir := aim_dir
	if dir == Vector2.ZERO:
		dir = player.movement.facing_direction
	if dir == Vector2.ZERO:
		dir = Vector2.DOWN

	var cardinal := _to_cardinal_4(dir)

	# Determine whether the body has an attack clip before play_attack can emit
	# its immediate no-animation fallback signal.
	_body_animation_pending = anim_controller != null and anim_controller.has_attack_animation(cardinal)
	if anim_controller != null:
		anim_controller.play_attack(cardinal)

	var suffix := anim_controller.get_facing_suffix() if anim_controller != null else "down"
	var flip_x := anim_controller.is_facing_flipped() if anim_controller != null else false
	var weapon: WeaponData = player.inventory.equipped_weapon
	_swing_damage = weapon.damage if weapon != null else unarmed_damage
	var active_time := unarmed_duration
	var weapon_animation_available := false

	if weapon != null:
		active_time = maxf(weapon.hitbox_active_time, 0.05)
		_cooldown_timer = maxf(weapon.attack_cooldown, 0.0)
		var frames = weapon.get_weapon_frames()
		var animation_name = "Attack-%s" % suffix
		if weapon_sprite != null and frames != null and frames.has_animation(animation_name):
			weapon_sprite.sprite_frames = frames
			weapon_sprite.flip_h = flip_x
			weapon_sprite.offset.x = flip_offset_x if flip_x else 0.0
			frames.set_animation_loop(animation_name, false)
			weapon_sprite.visible = true
			weapon_sprite.play(animation_name)
			weapon_animation_available = true
	else:
		_cooldown_timer = maxf(unarmed_cooldown, 0.0)
		if weapon_sprite != null:
			weapon_sprite.visible = false

	if hitbox != null:
		var rect = hitbox_shape.shape as RectangleShape2D if hitbox_shape != null else null
		var forward_half_extent = 12.0
		if rect != null:
			forward_half_extent = (rect.size.y if hitbox_forward_axis_is_y else rect.size.x) * 0.5

		hitbox.position = cardinal * (hitbox_clearance + forward_half_extent)

		match cardinal:
			Vector2.DOWN:
				hitbox.rotation = 0.0
			Vector2.LEFT:
				hitbox.rotation = PI * 0.5
			Vector2.UP:
				hitbox.rotation = PI
			Vector2.RIGHT:
				hitbox.rotation = -PI * 0.5

	if hitbox_shape != null:
		hitbox_shape.disabled = false
	_disable_hitbox_after(active_time, serial)

	if weapon == null:
		if not _body_animation_pending:
			_finish_after(unarmed_duration, serial)
	elif not weapon_animation_available and not _body_animation_pending:
		_finish_after(active_time + 0.08, serial)

func _on_weapon_anim_finished() -> void:
	if weapon_sprite != null and weapon_sprite.visible:
		weapon_sprite.visible = false
		_finish_attack()

func _on_body_attack_finished() -> void:
	if not _body_animation_pending:
		return
	_body_animation_pending = false
	if weapon_sprite == null or not weapon_sprite.visible:
		_finish_attack()

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body == player or _hit_targets.has(body.get_instance_id()):
		return
	if body.has_method("take_damage"):
		_hit_targets[body.get_instance_id()] = true
		body.take_damage(_swing_damage)

func _disable_hitbox_after(delay: float, serial: int) -> void:
	await get_tree().create_timer(maxf(delay, 0.05)).timeout
	if serial == _attack_serial and hitbox_shape != null:
		hitbox_shape.disabled = true

func _finish_after(delay: float, serial: int) -> void:
	await get_tree().create_timer(maxf(delay, 0.05)).timeout
	if serial == _attack_serial:
		_finish_attack()

func _finish_attack() -> void:
	if not _is_attacking:
		return
	_is_attacking = false
	_body_animation_pending = false
	if weapon_sprite != null:
		weapon_sprite.visible = false
	if hitbox_shape != null:
		hitbox_shape.disabled = true
