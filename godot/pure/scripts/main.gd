extends Node


func _ready() -> void:
	print(greeting(ProjectSettings.get_setting("application/config/name")))


func greeting(game_name: String) -> String:
	return "Hello from %s" % game_name
