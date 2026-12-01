extends Control

@onready var start_button: Button = $CenterContainer/MenuPanel/StartButton
@onready var exit_button: Button = $CenterContainer/MenuPanel/ExitButton


func _ready() -> void:
	start_button.pressed.connect(_start_game)
	exit_button.pressed.connect(_exit_game)
	start_button.grab_focus()


func _start_game() -> void:
	var scene_error: Error = get_tree().change_scene_to_file("res://scene/level/arena.tscn")
	if scene_error != OK:
		push_error("Unable to start the arena: %s" % error_string(scene_error))


func _exit_game() -> void:
	get_tree().quit()
