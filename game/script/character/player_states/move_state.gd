extends State


func physics_update(_delta: float) -> void:
	var player: PlayerCharacter = actor as PlayerCharacter
	if player == null:
		push_error("MoveState requires a PlayerCharacter actor.")
		return

	var movement_direction: Vector2 = player.get_move_direction()
	if movement_direction.is_zero_approx():
		player.move_character(Vector2.ZERO)
		transition_to(&"Idle")
		return

	player.move_character(movement_direction)
