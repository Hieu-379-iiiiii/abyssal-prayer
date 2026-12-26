class_name TestCubeEnemy
extends Entity
 
enum State { PATROL, CHASE, SEARCH, RETURN_HOME }
 
@export_group("Debug")
@export var debug_logs: bool = true
@export var log_prefix: String = "CubeAI"
 
@export_group("Home & Patrol")
@export var home_node_path: NodePath
@export var patrol_radius_tiles: int = 4
@export var patrol_wait_min: float = 0.8
@export var patrol_wait_max: float = 2.0
@export var arrive_distance: float = 10.0
 
@export_group("Perception & Memory")
@export var sight_range: float = 320.0
@export var memory_duration: float = 5.0
@export var wall_collision_mask: int = 1 # Match your Walls physics layer
@export var player_group: StringName = &"player"
@export var nav_grid_group: StringName = &"nav_grid"
 
@export_group("Attack")
@export var attack_damage: float = 10.0
@export var attack_range: float = 44.0
@export var attack_cooldown: float = 1.0
@export var self_knockback_force: float = 140.0
 
@export_group("References")
@export var nav_grid_path: NodePath
@export var player_path: NodePath
 
@onready var repath_timer: Timer = get_node_or_null("RepathTimer")
@onready var memory_timer: Timer = get_node_or_null("MemoryTimer")
 
var nav_grid: NavGrid
var player: Node2D
var home_node: Node2D
var home_pos: Vector2
 
var state: State = State.PATROL
var last_known_player_pos: Vector2 = Vector2.ZERO
var path: PackedVector2Array = PackedVector2Array()
var patrol_target: Vector2 = Vector2.ZERO
 
var _wait_timer: float = 0.0
var _attack_cd: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO
var _has_seen_player_once: bool = false
 
func _dbg(msg: String) -> void:
	if debug_logs:
		print("[%s #%d | %s] %s" % [log_prefix, get_instance_id(), State.keys()[state], msg])
 
func _ready() -> void:
	super._ready()
	add_to_group("enemy")
 
	home_pos = global_position
	if home_node_path != NodePath():
		home_node = get_node_or_null(home_node_path) as Node2D
		if home_node != null:
			home_pos = home_node.global_position
 
	if repath_timer != null:
		if not repath_timer.timeout.is_connected(_on_repath_timeout):
			repath_timer.timeout.connect(_on_repath_timeout)
		repath_timer.autostart = true
		if repath_timer.wait_time <= 0.0:
			repath_timer.wait_time = 0.25
		repath_timer.start()
	else:
		push_warning("[%s] Missing child Timer named 'RepathTimer'" % log_prefix)
 
	if memory_timer != null:
		memory_timer.one_shot = true
		if not memory_timer.timeout.is_connected(_on_memory_timeout):
			memory_timer.timeout.connect(_on_memory_timeout)
	else:
		push_warning("[%s] Missing child Timer named 'MemoryTimer'" % log_prefix)
 
	if not died.is_connected(_on_died):
		died.connect(_on_died)
 
	_resolve_refs(true)
	_pick_new_patrol_point()
	_dbg("Ready at %s | home=%s | hp=%.1f | speed=%.1f" % [global_position, home_pos, current_health, move_speed])
 
func _resolve_refs(initial: bool = false) -> void:
	if nav_grid == null or not is_instance_valid(nav_grid) or nav_grid.is_queued_for_deletion():
		nav_grid = null
		if nav_grid_path != NodePath():
			nav_grid = get_node_or_null(nav_grid_path) as NavGrid
		if nav_grid == null:
			nav_grid = get_tree().get_first_node_in_group(nav_grid_group) as NavGrid
		if nav_grid != null:
			_dbg("Bound NavGrid: %s" % nav_grid.name)
		elif initial:
			_dbg("NavGrid not found yet")
 
	if player == null or not is_instance_valid(player) or player.is_queued_for_deletion():
		player = null
		if player_path != NodePath():
			player = get_node_or_null(player_path) as Node2D
		if player == null:
			player = get_tree().get_first_node_in_group(player_group) as Node2D
		if player != null:
			_dbg("Bound dynamic Player: %s" % player.name)
		elif initial:
			_dbg("Player not found yet")
 
func _set_state(next_state: State, reason: String) -> void:
	if state == next_state:
		return
	state = next_state
	path.clear()
	_dbg("State -> %s (%s)" % [State.keys()[next_state], reason])
 
func _physics_process(delta: float) -> void:
	if is_dead:
		movement_direction = Vector2.ZERO
		velocity = Vector2.ZERO
		move_and_slide()
		return
 
	_resolve_refs(false)
 
	if _attack_cd > 0.0:
		_attack_cd = maxf(_attack_cd - delta, 0.0)
 
	if home_node != null and is_instance_valid(home_node):
		home_pos = home_node.global_position
 
	var can_see := _has_line_of_sight()
	if can_see:
		last_known_player_pos = player.global_position
		_has_seen_player_once = true
		if memory_timer != null:
			memory_timer.stop()
		_set_state(State.CHASE, "LOS clear")
	elif state == State.CHASE:
		if memory_timer != null:
			memory_timer.start(memory_duration)
		_set_state(State.SEARCH, "lost LOS at %s" % last_known_player_pos)
 
	match state:
		State.CHASE:
			_try_attack_player()
			_follow_path_or_direct()
		State.SEARCH:
			_follow_path_or_direct()
			if path.is_empty() and global_position.distance_to(last_known_player_pos) <= arrive_distance * 1.5:
				_set_state(State.RETURN_HOME, "reached last known pos")
				_build_path_to(home_pos)
		State.RETURN_HOME:
			_follow_path_or_direct()
			if global_position.distance_to(home_pos) <= arrive_distance:
				_set_state(State.PATROL, "back at home")
				_pick_new_patrol_point()
		State.PATROL:
			if _wait_timer > 0.0:
				_wait_timer -= delta
				movement_direction = Vector2.ZERO
			else:
				_follow_path_or_direct()
				if path.is_empty() or global_position.distance_to(patrol_target) <= arrive_distance:
					_wait_timer = randf_range(patrol_wait_min, patrol_wait_max)
					movement_direction = Vector2.ZERO
					_pick_new_patrol_point()
 
	# Let Entity apply movement_direction * move_speed + move_and_slide()
	super._physics_process(delta)
 
	# Decay knockback cleanly after Entity moves
	if _knockback_vel.length() > 1.0:
		velocity = _knockback_vel
		move_and_slide()
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 900.0 * delta)
 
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
			if not nav_grid.grid.is_in_boundsv(cell):
				continue
			if nav_grid.grid.is_point_solid(cell):
				continue
			if _is_cell_near_wall(cell):
				continue
			var candidate_world := nav_grid.cell_to_world(cell)
			if _is_segment_clear_of_walls(home_pos, candidate_world):
				candidates.append(cell)
 
	if candidates.is_empty():
		patrol_target = home_pos
		_dbg("No clear patrol cell around home; staying at home_pos")
		return
 
	var chosen := candidates[randi() % candidates.size()]
	patrol_target = nav_grid.cell_to_world(chosen)
	_build_path_to(patrol_target)
	_dbg("Patrol -> cell %s (%s), pts=%d" % [chosen, patrol_target, path.size()])
 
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
	# The player is the target, not a wall, so the ray must pass through it
	if player is CollisionObject2D and is_instance_valid(player):
		excluded.append(player.get_rid())
	query.exclude = excluded
	return space_state.intersect_ray(query).is_empty()
 
func _build_path_to(goal_world: Vector2) -> void:
	if nav_grid == null:
		path.clear()
		return
	path = nav_grid.find_path(global_position, goal_world)
	# The first point is the cell we're already in; walking back to it causes jitter
	if path.size() > 1:
		path.remove_at(0)
	if nav_grid.debug_enabled:
		nav_grid.set_debug_path(get_instance_id(), path)
	if path.is_empty():
		_dbg("EMPTY path from %s to %s" % [global_position, goal_world])
 
func _follow_path_or_direct() -> void:
	if path.is_empty():
		# Fallback if NavGrid returned empty while chasing with LOS
		if state == State.CHASE and player != null and is_instance_valid(player):
			var to_p := player.global_position - global_position
			movement_direction = to_p.normalized() if to_p.length() > arrive_distance else Vector2.ZERO
		else:
			movement_direction = Vector2.ZERO
		return
 
	var target := path[0]
	var to_target := target - global_position
	if to_target.length() <= arrive_distance:
		path.remove_at(0)
		if path.is_empty():
			movement_direction = Vector2.ZERO
			return
		target = path[0]
		to_target = target - global_position
 
	movement_direction = to_target.normalized()
 
func _try_attack_player() -> void:
	if player == null or not is_instance_valid(player) or _attack_cd > 0.0:
		return
	var dist := global_position.distance_to(player.global_position)
	if dist > attack_range:
		return
	if not _is_segment_clear_of_walls(global_position, player.global_position):
		return
 
	_attack_cd = attack_cooldown
	_dbg("HIT player (dist=%.1f, dmg=%.1f)" % [dist, attack_damage])
 
	if player.has_method("take_damage"):
		player.take_damage(attack_damage)
	elif "stats" in player and player.stats != null and player.stats.has_method("take_damage"):
		player.stats.take_damage(attack_damage)
 
	# Small self-recoil so the cube doesn't sit glued inside the player
	var away := (global_position - player.global_position).normalized()
	_knockback_vel = away * self_knockback_force
 
func _on_repath_timeout() -> void:
	if is_dead:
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
			if path.is_empty() and _wait_timer <= 0.0:
				_pick_new_patrol_point()
 
func _on_memory_timeout() -> void:
	if not _has_line_of_sight():
		_set_state(State.RETURN_HOME, "memory expired")
		_build_path_to(home_pos)
 
func take_damage(amount: float) -> void:
	super.take_damage(amount)
	_dbg("Took %.1f dmg -> hp=%.1f/%.1f" % [amount, current_health, max_health])
	if player != null and is_instance_valid(player) and not is_dead:
		var away := (global_position - player.global_position).normalized()
		_knockback_vel = away * (self_knockback_force * 1.2)
		last_known_player_pos = player.global_position
		_set_state(State.CHASE, "aggroed by hit")
 
func _on_died() -> void:
	_dbg("DIED")
	if repath_timer != null:
		repath_timer.stop()
	if memory_timer != null:
		memory_timer.stop()
	queue_free()
 
func _has_line_of_sight() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var to_player := player.global_position - global_position
	if to_player.length() > sight_range:
		return false
	return _is_segment_clear_of_walls(global_position, player.global_position)
 
