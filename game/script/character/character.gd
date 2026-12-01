class_name BaseCharacter
extends CharacterBody2D

@export var move_speed: float = 260.0


func move_character(direction: Vector2) -> void:
	var movement_direction: Vector2 = direction.limit_length(1.0)
	if not movement_direction.is_zero_approx():
		rotation = movement_direction.angle()
	velocity = movement_direction * move_speed
	move_and_slide()
