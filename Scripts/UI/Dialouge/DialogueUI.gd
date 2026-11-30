
class_name DialogueUI
extends CanvasLayer

signal advance_requested
signal skip_requested

@export_group("Text Animation")
@export var typing_speed: float = 35.0

@onready var root: Control = $Root

@onready var portrait: TextureRect = $Root/DialoguePanel/MarginContainer/VBoxContainer/HBoxContainer/CharacterPortrait

@onready var character_name: Label = $Root/DialoguePanel/MarginContainer/VBoxContainer/HBoxContainer/DialogueContent/CharacterName

@onready var dialogue_text: RichTextLabel = $Root/DialoguePanel/MarginContainer/VBoxContainer/HBoxContainer/DialogueContent/DialogueText

@onready var skip_button : Button = $Root/DialoguePanel/MarginContainer/VBoxContainer/ButtonContainer/SkipButton

var is_typing: bool = false
var typing_progress: float = 0.0


func _ready() -> void:
	root.hide()

	add_to_group("dialogue_ui")
	DialogueManager.register_ui(self)

	skip_button.pressed.connect(_on_skip_pressed)

	advance_requested.connect(DialogueManager.advance_dialogue)
	skip_requested.connect(DialogueManager.skip_typing)


func _process(delta: float) -> void:
	if not is_typing:
		return

	typing_progress += delta * typing_speed

	var total := dialogue_text.get_total_character_count()

	dialogue_text.visible_characters = min(
		int(typing_progress),
		total
	)

	if typing_progress >= total:
		is_typing = false
		dialogue_text.visible_characters = -1


func show_line(line: Dictionary) -> void:
	root.show()

	character_name.text = line.get("speaker", "")
	dialogue_text.text = line.get("text", "")

	var portrait_path: String = line.get("portrait", "")

	if portrait_path != "" and ResourceLoader.exists(portrait_path):
		portrait.texture = load(portrait_path) as Texture2D
	else:
		portrait.texture = null

	typing_progress = 0.0
	dialogue_text.visible_characters = 0
	is_typing = true


func skip_typing() -> void:
	if not is_typing:
		return

	dialogue_text.visible_characters = -1
	is_typing = false


func hide_dialogue() -> void:
	root.hide()
	is_typing = false


#func _on_skip_pressed() -> void:
	#skip_requested.emit()


func _on_dialogue_panel_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			advance_requested.emit()

func _on_skip_pressed() -> void:
	DialogueManager.end_dialogue(true)

		
func _unhandled_input(event: InputEvent) -> void:
	if not DialogueManager.is_active:
		return

	if event.is_action_pressed("ui_accept"):
		advance_requested.emit()
		get_viewport().set_input_as_handled()
		
	
	#var is_mouse_click = (
		#event is InputEventMouseButton
		#and event.button_index == MOUSE_BUTTON_LEFT
		#and event.pressed
	#)
#
	#if event.is_action_pressed("ui_accept") or is_mouse_click:
		#advance_requested.emit()
		#get_viewport().set_input_as_handled()
