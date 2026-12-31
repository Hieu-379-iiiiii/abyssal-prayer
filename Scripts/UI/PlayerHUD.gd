extends CanvasLayer

var player: Player

@onready var health_bar: ProgressBar = $HUD/HealthBar
@onready var stamina_bar: ProgressBar = $HUD/StaminaBar
@onready var mana_bar: ProgressBar = $HUD/ManaBar
@onready var inventory_ui: Control = $HUD/InventoryUI
@onready var hotbar_hud: HotbarHUD = $HotbarHUD
@onready var death_overlay: Control = $DeathOverlay
@onready var death_message: Label = $DeathOverlay/CenterContainer/Panel/VBoxContainer/Message
@onready var respawn_button: Button = $DeathOverlay/CenterContainer/Panel/VBoxContainer/RespawnButton
@onready var menu_button: Button = $DeathOverlay/CenterContainer/Panel/VBoxContainer/MenuButton


func set_player(new_player: Player) -> void:
	if health_bar == null or stamina_bar == null or mana_bar == null:
		push_error("PlayerHUD: A player stat bar is missing.")
		return
	respawn_button.pressed.connect(_on_respawn_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	
	# Disconnect previous player.
	if player != null and is_instance_valid(player):
		var old_stats = player.stats
		
		if old_stats.health_changed.is_connected(_on_health_changed):
			old_stats.health_changed.disconnect(_on_health_changed)
		if old_stats.stamina_changed.is_connected(_on_stamina_changed):
			old_stats.stamina_changed.disconnect(_on_stamina_changed)
		if old_stats.mana_changed.is_connected(_on_mana_changed):
			old_stats.mana_changed.disconnect(_on_mana_changed)
	
	player = new_player
	if inventory_ui != null:
		inventory_ui.set_player(player)
	if hotbar_hud != null:
		hotbar_hud.set_player(player)
	
	var stats = player.stats
	
	# Connect signals.
	stats.health_changed.connect(_on_health_changed)
	stats.stamina_changed.connect(_on_stamina_changed)
	stats.mana_changed.connect(_on_mana_changed)
	player.anim.death_animation_finished.connect(_on_death_animation_finished)
	
	# Initialize UI using current values and dynamic max values.
	_on_health_changed(stats.current_health, stats.current_max_health)
	_on_stamina_changed(stats.current_stamina, stats.current_max_stamina)
	_on_mana_changed(stats.current_mana, stats.max_mana)


func _on_health_changed(current: float, maximum: float) -> void:
	update_health(current, maximum)


func _on_stamina_changed(current: float, maximum: float) -> void:
	update_stamina(current, maximum)


func _on_mana_changed(current: float, maximum: float) -> void:
	mana_bar.max_value = maximum
	mana_bar.value = current


func update_health(current: float, maximum: float) -> void:
	health_bar.max_value = maximum
	health_bar.value = current


func update_stamina(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current


func _on_death_animation_finished() -> void:
	death_message.text = "You have fallen."
	death_overlay.show()
	respawn_button.grab_focus()


func _on_respawn_pressed() -> void:
	if player == null:
		return
	var checkpoint_scene := GameManager.respawn_scene_path
	if checkpoint_scene.is_empty():
		checkpoint_scene = get_tree().current_scene.scene_file_path
	player.stats.is_dead = false
	player.stats.current_health = player.stats.current_max_health
	player.stats.current_stamina = player.stats.current_max_stamina
	player.stats.health_changed.emit(player.stats.current_health, player.stats.current_max_health)
	player.stats.stamina_changed.emit(player.stats.current_stamina, player.stats.current_max_stamina)
	GameManager.player_global_pos = GameManager.respawn_global_pos
	SceneLoader.pending_restore_data = SaveManager.build_game_data(
		checkpoint_scene,
		GameManager.respawn_global_pos
	)
	SceneLoader.load_scene(checkpoint_scene)


func _on_menu_pressed() -> void:
	SaveManager.save_current_game()
	SceneLoader.load_scene("res://Scenes/Main_menu.tscn")
