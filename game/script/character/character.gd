class_name BaseCharacter
extends CharacterBody2D


signal health_changed(current_health: int, maximum_health: int)
signal died


@export var move_speed: float = 260.0
@export var max_health: int = 100

var health: int = 100
var damage_flash_tween: Tween


@onready var character_visual: CanvasItem = get_node_or_null("Visual") as CanvasItem


func _ready() -> void:
	health = max_health


func move_character(direction: Vector2) -> void:
	var movement_direction: Vector2 = direction.limit_length(1.0)
	if not movement_direction.is_zero_approx():
		rotation = movement_direction.angle()
	velocity = movement_direction * move_speed
	move_and_slide()


func take_damage(amount: int) -> void:
	if amount <= 0 or health <= 0:
		return

	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	_flash_damage()
	if health == 0:
		died.emit()


func heal(amount: int) -> bool:
	if amount <= 0 or health <= 0:
		return false

	var previous_health: int = health
	health = mini(health + amount, max_health)
	if health == previous_health:
		return false
	health_changed.emit(health, max_health)
	return true


func _flash_damage() -> void:
	if character_visual == null:
		return
	if damage_flash_tween != null and damage_flash_tween.is_running():
		damage_flash_tween.kill()

	character_visual.modulate = Color(1.0, 0.42, 0.42, 1.0)
	damage_flash_tween = create_tween()
	damage_flash_tween.tween_property(
		character_visual,
		"modulate",
		Color.WHITE,
		0.14,
	)
