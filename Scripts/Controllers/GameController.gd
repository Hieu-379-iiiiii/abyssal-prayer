extends Node

func _ready() -> void:
	call_deferred("_spawn_player")


func _spawn_player() -> void:
	if get_tree().get_first_node_in_group("player") != null:
		return
	if GameManager.player_scene == null:
		push_error("GameController: GameManager.player_scene is not assigned.")
		return

	var restore_data := SceneLoader.pending_restore_data.duplicate(true)
	var saved_game: Dictionary = restore_data.get("game", {})
	var saved_position: Variant = saved_game.get("position", GameManager.player_global_pos)
	if saved_position is Vector2:
		GameManager.player_global_pos = saved_position

	var player_instance := GameManager.player_scene.instantiate() as Player
	if player_instance == null:
		push_error("GameController: Failed to instantiate the player scene.")
		return
	get_parent().add_child(player_instance)
	player_instance.global_position = GameManager.player_global_pos

	if not restore_data.is_empty():
		SaveManager.apply_game_data(restore_data, player_instance)
		player_instance.global_position = GameManager.player_global_pos
		SceneLoader.pending_restore_data.clear()

	var current_scene := get_tree().current_scene
	if current_scene != null:
		GameManager.respawn_scene_path = current_scene.scene_file_path
		GameManager.respawn_global_pos = player_instance.global_position

	var player_hud := get_node_or_null("../PlayerHud")
	if player_hud != null:
		player_hud.call("set_player", player_instance)

	if restore_data.is_empty():
		SaveManager.save_current_game()

	#get_tree().create_timer(0.2).timeout.connect(_debug_dump_ui_and_cameras)


#func _debug_dump_ui_and_cameras() -> void:
	#print("=== DEBUG DUMP: UI & CAMERAS ===")
	#print("Viewport size: ", get_viewport().get_visible_rect().size)
	#print("Canvas transform: ", get_viewport().get_canvas_transform())
	#_walk_node(get_tree().current_scene)
	#print("=== END DEBUG DUMP ===")
#
#func _walk_node(node: Node) -> void:
	#if node is Camera2D:
		#var cam = node as Camera2D
		#print("[Camera2D] path=", node.get_path(),
			#" enabled=", cam.enabled,
			#" zoom=", cam.zoom,
			#" global_pos=", cam.global_position)

	#if node is CanvasLayer:
		#var layer = node as CanvasLayer
		#print("[CanvasLayer] path=", node.get_path(),
			#" layer=", layer.layer,
			#" visible=", layer.visible,
			#" scale=", layer.scale)

	#if node is Control:
		#var ctrl = node as Control
		#var font_size = ctrl.get_theme_font_size("font_size")
		#var font_res = ctrl.get_theme_font("font")
		#var font_name = font_res.resource_path if font_res else "DEFAULT/NONE"
		#var extra = ""
		#
		#if ctrl is Label:
			#extra = " text=%s" % JSON.stringify((ctrl as Label).text)
		#elif ctrl is RichTextLabel:
			#extra = " rtl_text=%s" % JSON.stringify((ctrl as RichTextLabel).text)

		#print("[Control:%s] path=%s visible=%s pos=%s gpos=%s size=%s scale=%s z_index=%s z_rel=%s font_size=%s font=%s%s" % [
			#ctrl.get_class(),
			#ctrl.get_path(),
			#ctrl.visible,
			#ctrl.position,
			#ctrl.global_position,
			#ctrl.size,
			#ctrl.scale,
			#ctrl.z_index,
			#ctrl.z_as_relative,
			#font_size,
			#font_name,
			#extra
		#])

	#for child in node.get_children():
		#_walk_node(child)
