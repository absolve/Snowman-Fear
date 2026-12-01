extends State


func physics_update(_delta: float) -> void:
	var player: PlayerCharacter = actor as PlayerCharacter
	if player == null:
		push_error("IdleState requires a PlayerCharacter actor.")
		return

	if not player.get_move_direction().is_zero_approx():
		transition_to(&"Move")
