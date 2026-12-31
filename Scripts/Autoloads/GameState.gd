# Why is this called Player manager? No idea... I made a mistake of naming it and now too lazy to fix :3
extends Node
var player_scene = preload("res://Scenes/Entities/Player/Player.tscn")
const NEW_GAME_DIALOGUE_PATH = "res://Data/Dialogue/OnNewGame_0.json"
var player_global_pos : Vector2 = Vector2.ZERO
var respawn_scene_path: String = ""
var respawn_global_pos: Vector2 = Vector2.ZERO
