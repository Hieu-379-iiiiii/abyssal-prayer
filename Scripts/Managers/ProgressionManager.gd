extends Node

# Stores completed actions and story progression.
var flags: Dictionary = {}


func set_flag(flag: String, value: bool = true) -> void:
	flags[flag] = value
	print("Progression updated: ", flag, " = ", value)


func get_flag(flag: String, default_value: bool = false) -> bool:
	return flags.get(flag, default_value)


func has_flag(flag: String) -> bool:
	return get_flag(flag)


func reset_progression() -> void:
	flags.clear()


# Prepare data for saving.
func get_save_data() -> Dictionary:
	return {
		"flags": flags.duplicate()
	}


# Restore data from a save file.
func load_save_data(data: Dictionary) -> void:
	flags = data.get("flags", {}).duplicate()
