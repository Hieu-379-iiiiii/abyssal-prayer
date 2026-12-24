class_name DialogueStage
extends Resource

@export_group("Dialogue")
@export_range(0, 99) var dialogue_id: int = 1
@export_file("*.json") var dialogue_file: String = ""

@export_group("Conditions")
@export var required_flags: Array[String] = []
@export var forbidden_flags: Array[String] = []

@export_group("Item Conditions")
@export var required_items: Dictionary = {} 

@export_group("Completion")
@export var completion_flags: Array[String] = []
@export var consume_required_items: bool = false
@export var reward_items: Dictionary = {}   

func can_play() -> bool:
	# Every required flag must be true.
	for flag in required_flags:
		if not ProgressionManager.has_flag(flag):
			return false

	# Every forbidden flag must be false.
	for flag in forbidden_flags:
		if ProgressionManager.has_flag(flag):
			return false
			
	for item_id in required_items:
		if not InventoryManager.has_item(item_id, required_items[item_id]):
			return false

	return true
