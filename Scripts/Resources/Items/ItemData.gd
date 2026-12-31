class_name ItemData
extends Resource

enum Category { MATERIAL, WEAPON, MAGIC_FOCUS, CONSUMABLE, QUEST }

@export var id: String = ""
@export var display_name: String = ""
@export var icon: Texture2D
@export var category: Category = Category.MATERIAL
@export var is_stackable: bool = true
@export var max_stack: int = 99
@export var damage: int = 0
@export var mana_cost: int = 0
@export var health_restore: float = 0.0
@export var mana_restore: float = 0.0
