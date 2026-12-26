extends Node

func _ready() -> void:
	var player_instance = GameManager.player_scene.instantiate()

	get_parent().add_child.call_deferred(player_instance)
	player_instance.set_deferred("global_position", GameManager.player_global_pos)
	
	var player_hud = get_node_or_null("../PlayerHud") as CanvasLayer
	if player_hud:
		player_hud.call_deferred("set_player", player_instance)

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
