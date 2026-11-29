
class_name InteractionComponent
extends Area2D

@export_group("Dialogue")
@export_file("*.json") var dialogue_file: String = ""

@export_group("Interaction")
@export var interaction_enabled: bool = true

@onready var prompt: Control = $InteractionPrompt

var player_in_range: bool = false


func _ready() -> void:
	prompt.hide()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)

func _on_dialogue_started() -> void:
	prompt.hide()


func _on_dialogue_ended() -> void:
	if player_in_range and interaction_enabled:
		prompt.show()

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_in_range = true

	if interaction_enabled and not DialogueManager.is_active:
		prompt.show()


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_in_range = false
	prompt.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not interaction_enabled:
		return

	if not player_in_range:
		return

	if DialogueManager.is_active:
		return

	if event.is_action_pressed("interact"):
		start_interaction()
		get_viewport().set_input_as_handled()


func start_interaction() -> void:
	if dialogue_file.is_empty():
		push_warning("No dialogue file assigned!")
		return

	DialogueManager.start_dialogue(dialogue_file)


func interact() -> void:
	print("Interacting with: ", dialogue_file)
