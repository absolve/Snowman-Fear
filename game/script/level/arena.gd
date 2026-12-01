extends Node2D


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var scene_error: Error = get_tree().change_scene_to_file("res://scene/main.tscn")
		if scene_error != OK:
			push_error("Unable to return to the welcome screen: %s" % error_string(scene_error))
