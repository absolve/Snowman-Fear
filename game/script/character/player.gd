class_name PlayerCharacter
extends BaseCharacter


func get_move_direction() -> Vector2:
	return Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down",
	)
