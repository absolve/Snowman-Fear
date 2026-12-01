class_name ArenaHUD
extends CanvasLayer


signal pause_requested


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		pause_requested.emit()
		get_viewport().set_input_as_handled()
