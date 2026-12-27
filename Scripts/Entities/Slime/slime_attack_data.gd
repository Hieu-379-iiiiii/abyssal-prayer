class_name SlimeAttackData
extends Resource

@export var attack_name: StringName = &"Attack_1_right"
@export var animation_name: StringName = &"Attack_1_right"
@export var damage: float = 10.0
@export var mana_cost: float = 0.0
@export var trigger_range: float = 64.0

@export_group("Timing (Dodge Window)")
@export var telegraph_time: float = 0.45   # Wind-up / dodge cue before hitbox turns on
@export var active_time: float = 0.16      # How long AttackHitbox stays live
@export var recovery_time: float = 0.35    # End lag before next action
@export var hitbox_scale: Vector2 = Vector2.ONE
