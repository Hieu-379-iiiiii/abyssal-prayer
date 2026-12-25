extends Node

# Stores completed actions and story progression.
var flags: Dictionary = {}

# Tracks the current dialogue sequence of each object.
var interaction_steps: Dictionary = {}


func get_interaction_step(object_id: String) -> int:
	return interaction_steps.get(object_id, 1)


func advance_interaction_step(object_id: String) -> void:
	interaction_steps[object_id] = get_interaction_step(object_id) + 1
	
	print(
		"Interaction progression: ",
		object_id,
		" -> ",
		interaction_steps[object_id]
	)

func set_flag(flag: String, value: bool = true) -> void:
	flags[flag] = value
	#print("Progression updated: ", flag, " = ", value)


func get_flag(flag: String, default_value: bool = false) -> bool:
	return flags.get(flag, default_value)


func has_flag(flag: String) -> bool:
	return get_flag(flag)


func reset_progression() -> void:
	flags.clear()
	interaction_steps.clear()


# Prepare data for saving.
func get_save_data() -> Dictionary:
	return {
		"flags": flags.duplicate(),
		"interaction_steps": interaction_steps.duplicate()
		}


func load_save_data(data: Dictionary) -> void:
	flags = data.get("flags", {}).duplicate()
	interaction_steps = data.get("interaction_steps", {}).duplicate()
