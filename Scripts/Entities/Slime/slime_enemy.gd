class_name SlimeEnemy
extends Entity

enum State { PATROL, CHASE, SEARCH, RETURN_HOME, ATTACKING }

@export_group("Debug")
@export var debug_logs: bool = true
@export var log_prefix: String = "SlimeAI"

@export_group("Home & Patrol")
@export var home_node_path: NodePath
@export var patrol_radius_tiles: int = 4
@export var patrol_wait_min: float = 0.8
@export var patrol_wait_max: float = 2.0
@export var arrive_distance: float = 10.0

@export_group("Hop & Rest Movement")
@export var hop_speed_multiplier: float = 1.1
@export var hop_duration: float = 1.5
@export var rest_duration_min: float = 0.45
@export var rest_duration_max: float = 0.90
@export var out_of_mana_rest_time: float = 1.0

@export_group("Mana")
@export var max_mana: float = 50
@export var starting_mana: float = 50
@export var mana_regen_per_sec: float = 5.0

@export_group("Attacks (Highest Cost First)")
@export var attacks: Array[SlimeAttackData] = []
#@export var telegraph_modulate: Color = Color(1.25, 0.55, 0.55, 1.0)
@export var self_knockback_force: float = 120.0

@export_group("Perception & Memory")
@export var sight_range: float = 320.0
@export var memory_duration: float = 5.0
@export var wall_collision_mask: int = 1
@export var player_group: StringName = &"player"
@export var nav_grid_group: StringName = &"nav_grid"

@export_group("References")
@export var nav_grid_path: NodePath
@export var player_path: NodePath

@onready var repath_timer: Timer = get_node_or_null("RepathTimer")
@onready var memory_timer: Timer = get_node_or_null("MemoryTimer")
@onready var anim_comp: SlimeAnimationComponent = get_node_or_null("SlimeAnimationComponent")
@onready var detection_area: Area2D = get_node_or_null("AttackDetectionArea")
@onready var attack_hitbox: Area2D = get_node_or_null("AttackHitbox")
@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

var nav_grid: NavGrid
var player: Node2D
var home_node: Node2D
var home_pos: Vector2

var state: State = State.PATROL
var _resume_state_after_attack: State = State.CHASE
var current_mana: float = 100.0
var last_known_player_pos: Vector2 = Vector2.ZERO
var path: PackedVector2Array = PackedVector2Array()
var patrol_target: Vector2 = Vector2.ZERO

var _hop_timer: float = 0.0
var _rest_timer: float = 0.0
var _is_hopping: bool = false
var _hop_dir: Vector2 = Vector2.ZERO

var _attack_phase_timer: float = 0.0
var _attack_phase: int = 0 # 0=none, 1=telegraph, 2=active, 3=recovery
var _active_attack: SlimeAttackData = null
var _hit_targets_this_swing: Dictionary = {}
var _player_in_detection_area: bool = false

var _knockback_vel: Vector2 = Vector2.ZERO
var _default_sprite_modulate: Color = Color.WHITE

func _dbg(msg: String) -> void:
	if debug_logs:
		print("[%s #%d | %s] %s" % [log_prefix, get_instance_id(), State.keys()[state], msg])

func _ready() -> void:
	super._ready()
	add_to_group("enemy")

	current_mana = clampf(starting_mana, 0.0, max_mana)
	if sprite != null:
		_default_sprite_modulate = sprite.modulate

	home_pos = global_position
	if home_node_path != NodePath():
		home_node = get_node_or_null(home_node_path) as Node2D
		if home_node != null:
			home_pos = home_node.global_position

	_setup_timers()
	_setup_areas()

	if not died.is_connected(_on_died):
		died.connect(_on_died)

	if attacks.is_empty():
		attacks = _build_default_attacks()

	_resolve_refs(true)
	_pick_new_patrol_point()
	_dbg("Ready at %s | mana=%.1f/%.1f" % [global_position, current_mana, max_mana])

func _build_default_attacks() -> Array[SlimeAttackData]:
	var a1 := SlimeAttackData.new()
	a1.attack_name = &"Attack_1_right"
	a1.animation_name = &"Attack_1_right"
	a1.damage = 10.0
	a1.mana_cost = 15.0
	a1.trigger_range = 62.0
	a1.telegraph_time = 0.45
	a1.active_time = 0.16
	a1.recovery_time = 0.35

	var a2 := SlimeAttackData.new()
	a2.attack_name = &"Attack_2_right"
	a2.animation_name = &"Attack_2_right"
	a2.damage = 18.0
	a2.mana_cost = 35.0
	a2.trigger_range = 74.0
	a2.telegraph_time = 0.55
	a2.active_time = 0.18
	a2.recovery_time = 0.45
	a2.hitbox_scale = Vector2(1.2, 1.1)

	var a3 := SlimeAttackData.new()
	a3.attack_name = &"Attack_3_right"
	a3.animation_name = &"Attack_3_right"
	a3.damage = 30.0
	a3.mana_cost = 60.0
	a3.trigger_range = 88.0
	a3.telegraph_time = 0.72
	a3.active_time = 0.22
	a3.recovery_time = 0.60
	a3.hitbox_scale = Vector2(1.45, 1.25)

	return [a3, a2, a1]

func _setup_timers() -> void:
	if repath_timer != null:
		if not repath_timer.timeout.is_connected(_on_repath_timeout):
			repath_timer.timeout.connect(_on_repath_timeout)
		repath_timer.autostart = true
		if repath_timer.wait_time <= 0.0:
			repath_timer.wait_time = 0.25
		repath_timer.start()

	if memory_timer != null:
		memory_timer.one_shot = true
		if not memory_timer.timeout.is_connected(_on_memory_timeout):
			memory_timer.timeout.connect(_on_memory_timeout)

func _setup_areas() -> void:
	if attack_hitbox != null:
		attack_hitbox.monitoring = false
		if not attack_hitbox.area_entered.is_connected(_on_hitbox_entered):
			attack_hitbox.area_entered.connect(_on_hitbox_entered)
		if not attack_hitbox.body_entered.is_connected(_on_hitbox_entered):
			attack_hitbox.body_entered.connect(_on_hitbox_entered)

	if detection_area != null:
		if not detection_area.body_entered.is_connected(_on_detection_body_entered):
			detection_area.body_entered.connect(_on_detection_body_entered)
		if not detection_area.body_exited.is_connected(_on_detection_body_exited):
			detection_area.body_exited.connect(_on_detection_body_exited)

func _resolve_refs(initial: bool = false) -> void:
	if nav_grid == null or not is_instance_valid(nav_grid) or nav_grid.is_queued_for_deletion():
		nav_grid = null
		if nav_grid_path != NodePath():
			nav_grid = get_node_or_null(nav_grid_path) as NavGrid
		if nav_grid == null:
			nav_grid = get_tree().get_first_node_in_group(nav_grid_group) as NavGrid
		if nav_grid != null and initial:
			_dbg("Bound NavGrid: %s" % nav_grid.name)

	if player == null or not is_instance_valid(player) or player.is_queued_for_deletion():
		player = null
		if player_path != NodePath():
			player = get_node_or_null(player_path) as Node2D
		if player == null:
			player = get_tree().get_first_node_in_group(player_group) as Node2D
		if player != null and initial:
			_dbg("Bound Player: %s" % player.name)

func _set_state(next_state: State, reason: String) -> void:
	if state == next_state:
		return
	state = next_state
	if next_state != State.ATTACKING:
		path.clear()
		_is_hopping = false
		_hop_timer = 0.0
	_dbg("State -> %s (%s)" % [State.keys()[next_state], reason])

func _physics_process(delta: float) -> void:
	if is_dead:
		movement_direction = Vector2.ZERO
		velocity = Vector2.ZERO
		move_and_slide()
		return

	_resolve_refs(false)
	current_mana = minf(current_mana + mana_regen_per_sec * delta, max_mana)

	if home_node != null and is_instance_valid(home_node):
		home_pos = home_node.global_position

	if state == State.ATTACKING:
		_process_attack_state(delta)
		movement_direction = Vector2.ZERO
		velocity = _knockback_vel
		move_and_slide()
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 900.0 * delta)
		return

	var can_see := _has_line_of_sight()
	if can_see:
		last_known_player_pos = player.global_position
		if memory_timer != null:
			memory_timer.stop()
		_set_state(State.CHASE, "LOS clear")
	elif state == State.CHASE:
		if memory_timer != null:
			memory_timer.start(memory_duration)
		_set_state(State.SEARCH, "lost LOS at %s" % last_known_player_pos)

	if state == State.CHASE and _try_start_highest_attack():
		return

	match state:
		State.CHASE:
			_process_hop_movement(delta, _compute_path_direction())
		State.SEARCH:
			_process_hop_movement(delta, _compute_path_direction())
			if path.is_empty() and global_position.distance_to(last_known_player_pos) <= arrive_distance * 1.5:
				_set_state(State.RETURN_HOME, "reached last known pos")
				_build_path_to(home_pos)
		State.RETURN_HOME:
			_process_hop_movement(delta, _compute_path_direction())
			if global_position.distance_to(home_pos) <= arrive_distance:
				_set_state(State.PATROL, "back at home")
				_pick_new_patrol_point()
		State.PATROL:
			if path.is_empty() or global_position.distance_to(patrol_target) <= arrive_distance:
				_rest_timer = maxf(_rest_timer, randf_range(patrol_wait_min, patrol_wait_max))
				_is_hopping = false
				_pick_new_patrol_point()
			_process_hop_movement(delta, _compute_path_direction())

	var saved_speed := move_speed
	if _is_hopping:
		move_speed *= hop_speed_multiplier
	super._physics_process(delta)
	move_speed = saved_speed

	if _knockback_vel.length() > 1.0:
		velocity = _knockback_vel
		move_and_slide()
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 900.0 * delta)

func _process_hop_movement(delta: float, desired_dir: Vector2) -> void:
	if _is_hopping:
		_hop_timer -= delta
		movement_direction = _hop_dir
		if anim_comp != null:
			anim_comp.set_facing_from_vector(_hop_dir)
			anim_comp.play_jump()
		if _hop_timer <= 0.0:
			_is_hopping = false
			_rest_timer = randf_range(rest_duration_min, rest_duration_max)
			movement_direction = Vector2.ZERO
		return

	movement_direction = Vector2.ZERO
	if desired_dir != Vector2.ZERO and anim_comp != null:
		anim_comp.set_facing_from_vector(desired_dir)

	if _rest_timer > 0.0:
		_rest_timer -= delta
		if anim_comp != null:
			anim_comp.play_idle()
		return

	if desired_dir != Vector2.ZERO:
		_hop_dir = desired_dir.normalized()
		_is_hopping = true
		_hop_timer = hop_duration
		movement_direction = _hop_dir
		if anim_comp != null:
			anim_comp.set_facing_from_vector(_hop_dir)
			anim_comp.play_jump()
	else:
		if anim_comp != null:
			anim_comp.play_idle()

func _pick_best_attack() -> SlimeAttackData:
	if player == null or not is_instance_valid(player):
		return null
	var dist := global_position.distance_to(player.global_position)
	var sorted := attacks.duplicate()
	sorted.sort_custom(func(a: SlimeAttackData, b: SlimeAttackData) -> bool:
		return a.mana_cost > b.mana_cost
	)
	for atk in sorted:
		if atk == null:
			continue
		var in_range = _player_in_detection_area or (dist <= atk.trigger_range)
		if in_range and current_mana >= atk.mana_cost:
			return atk
	return null

func _try_start_highest_attack() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var dist := global_position.distance_to(player.global_position)
	var any_in_range := _player_in_detection_area
	if not any_in_range:
		for atk in attacks:
			if atk != null and dist <= atk.trigger_range:
				any_in_range = true
				break
	if not any_in_range:
		return false
	if not _is_segment_clear_of_walls(global_position, player.global_position):
		return false

	var chosen := _pick_best_attack()
	if chosen == null:
		# Mindless slime cannot afford any attack -> rest and regenerate mana
		_is_hopping = false
		_rest_timer = maxf(_rest_timer, out_of_mana_rest_time)
		movement_direction = Vector2.ZERO
		if anim_comp != null:
			anim_comp.play_idle()
		return false

	current_mana = maxf(current_mana - chosen.mana_cost, 0.0)
	_resume_state_after_attack = state
	_active_attack = chosen
	_hit_targets_this_swing.clear()
	_attack_phase = 1
	_attack_phase_timer = maxf(chosen.telegraph_time, 0.05)

	var to_player := player.global_position - global_position
	if anim_comp != null:
		anim_comp.set_facing_from_vector(to_player)
		anim_comp.play_attack(chosen.animation_name)

	if attack_hitbox != null:
		attack_hitbox.scale = Vector2(float(anim_comp.facing_sign if anim_comp != null else 1), 1.0) * chosen.hitbox_scale
		attack_hitbox.monitoring = false

	#if sprite != null:
		#sprite.modulate = telegraph_modulate

	_set_state(State.ATTACKING, "using %s (mana=%.1f)" % [chosen.attack_name, current_mana])
	_dbg("Attack %s | dmg=%.1f | cost=%.1f | rem_mana=%.1f" % [chosen.attack_name, chosen.damage, chosen.mana_cost, current_mana])
	return true

func _process_attack_state(delta: float) -> void:
	_attack_phase_timer -= delta
	match _attack_phase:
		1: # Telegraph (dodge window)
			if _attack_phase_timer <= 0.0:
				_attack_phase = 2
				_attack_phase_timer = maxf(_active_attack.active_time, 0.05)
				if sprite != null:
					sprite.modulate = _default_sprite_modulate
				if attack_hitbox != null:
					attack_hitbox.monitoring = true
				_check_overlapping_hitbox_targets()
		2: # Active hitbox
			_check_overlapping_hitbox_targets()
			if _attack_phase_timer <= 0.0:
				_attack_phase = 3
				_attack_phase_timer = maxf(_active_attack.recovery_time, 0.05)
				if attack_hitbox != null:
					attack_hitbox.monitoring = false
		3: # Recovery
			if _attack_phase_timer <= 0.0:
				_finish_attack()

func _finish_attack() -> void:
	_attack_phase = 0
	_active_attack = null
	if attack_hitbox != null:
		attack_hitbox.monitoring = false
	if sprite != null:
		sprite.modulate = _default_sprite_modulate
	_rest_timer = randf_range(rest_duration_min, rest_duration_max)
	_set_state(_resume_state_after_attack, "attack complete")

func _check_overlapping_hitbox_targets() -> void:
	if attack_hitbox == null or not attack_hitbox.monitoring or _active_attack == null:
		return
	for body in attack_hitbox.get_overlapping_bodies():
		_apply_attack_to_node(body)
	for area in attack_hitbox.get_overlapping_areas():
		_apply_attack_to_node(area)

func _on_hitbox_entered(node: Node) -> void:
	if _attack_phase != 2 or _active_attack == null:
		return
	_apply_attack_to_node(node)

func _apply_attack_to_node(node: Node) -> void:
	if node == null or node == self or _active_attack == null:
		return
	var target: Node = node
	if not target.is_in_group(player_group) and target.get_parent() != null and target.get_parent().is_in_group(player_group):
		target = target.get_parent()
	if not target.is_in_group(player_group):
		return

	var id = target.get_instance_id()
	if _hit_targets_this_swing.has(id):
		return
	_hit_targets_this_swing[id] = true

	if target.has_method("take_damage"):
		target.take_damage(_active_attack.damage)
	elif "stats" in target and target.stats != null and target.stats.has_method("take_damage"):
		target.stats.take_damage(_active_attack.damage)

	if target is Node2D:
		var away = (global_position - (target as Node2D).global_position).normalized()
		_knockback_vel = away * self_knockback_force

func _on_detection_body_entered(body: Node) -> void:
	if body.is_in_group(player_group):
		_player_in_detection_area = true

func _on_detection_body_exited(body: Node) -> void:
	if body.is_in_group(player_group):
		_player_in_detection_area = false

func _compute_path_direction() -> Vector2:
	if path.is_empty():
		if state == State.CHASE and player != null and is_instance_valid(player):
			var to_p := player.global_position - global_position
			return to_p.normalized() if to_p.length() > arrive_distance else Vector2.ZERO
		return Vector2.ZERO

	var target := path[0]
	var to_target := target - global_position
	if to_target.length() <= arrive_distance:
		path.remove_at(0)
		if path.is_empty():
			return Vector2.ZERO
		target = path[0]
		to_target = target - global_position
	return to_target.normalized()

func _pick_new_patrol_point() -> void:
	if nav_grid == null or nav_grid.wall_layer == null:
		patrol_target = home_pos
		return
	var center_cell := nav_grid.world_to_cell(home_pos)
	var candidates: Array[Vector2i] = []
	for dx in range(-patrol_radius_tiles, patrol_radius_tiles + 1):
		for dy in range(-patrol_radius_tiles, patrol_radius_tiles + 1):
			if dx == 0 and dy == 0:
				continue
			var cell := center_cell + Vector2i(dx, dy)
			if not nav_grid.grid.is_in_boundsv(cell) or nav_grid.grid.is_point_solid(cell):
				continue
			if _is_cell_near_wall(cell):
				continue
			var candidate_world := nav_grid.cell_to_world(cell)
			if _is_segment_clear_of_walls(home_pos, candidate_world):
				candidates.append(cell)
	if candidates.is_empty():
		patrol_target = home_pos
		return
	var chosen: Vector2i = candidates[randi() % candidates.size()]
	patrol_target = nav_grid.cell_to_world(chosen)
	_build_path_to(patrol_target)

func _is_cell_near_wall(cell: Vector2i) -> bool:
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var n = cell + d
		if nav_grid.grid.is_in_boundsv(n) and nav_grid.grid.is_point_solid(n):
			return true
	return false

func _is_segment_clear_of_walls(a: Vector2, b: Vector2) -> bool:
	var space_state := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(a, b, wall_collision_mask)
	var excluded: Array[RID] = [get_rid()]
	if player is CollisionObject2D and is_instance_valid(player):
		excluded.append(player.get_rid())
	query.exclude = excluded
	return space_state.intersect_ray(query).is_empty()

func _build_path_to(goal_world: Vector2) -> void:
	if nav_grid == null:
		path.clear()
		return
	path = nav_grid.find_path(global_position, goal_world)
	if path.size() > 1:
		path.remove_at(0)
	if nav_grid.debug_enabled:
		nav_grid.set_debug_path(get_instance_id(), path)

func _on_repath_timeout() -> void:
	if is_dead or state == State.ATTACKING:
		return
	_resolve_refs(false)
	match state:
		State.CHASE:
			if player != null and is_instance_valid(player):
				_build_path_to(player.global_position)
		State.SEARCH:
			_build_path_to(last_known_player_pos)
		State.RETURN_HOME:
			_build_path_to(home_pos)
		State.PATROL:
			if path.is_empty() and _rest_timer <= 0.0:
				_pick_new_patrol_point()

func _on_memory_timeout() -> void:
	if state != State.ATTACKING and not _has_line_of_sight():
		_set_state(State.RETURN_HOME, "memory expired")
		_build_path_to(home_pos)

func take_damage(amount: float) -> void:
	super.take_damage(amount)
	if is_dead:
		return
	if anim_comp != null:
		anim_comp.play_hurt()
	if player != null and is_instance_valid(player):
		var away := (global_position - player.global_position).normalized()
		_knockback_vel = away * (self_knockback_force * 1.2)
		last_known_player_pos = player.global_position
		if state != State.ATTACKING:
			_set_state(State.CHASE, "aggroed by hit")

func _on_died() -> void:
	_dbg("DIED")
	if attack_hitbox != null:
		attack_hitbox.monitoring = false
	if sprite != null:
		sprite.modulate = _default_sprite_modulate
	if repath_timer != null:
		repath_timer.stop()
	if memory_timer != null:
		memory_timer.stop()
	if anim_comp != null:
		await anim_comp.play_dead()
	queue_free()

func _has_line_of_sight() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var to_player := player.global_position - global_position
	if to_player.length() > sight_range:
		return false
	return _is_segment_clear_of_walls(global_position, player.global_position)
