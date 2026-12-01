class_name SnowballProjectile
extends Area2D


var owner_character: CharacterBody2D
var direction: Vector2 = Vector2.RIGHT
var speed: float = 700.0
var damage: int = 1
var radius: float = 8.0
var lifetime: float = 2.5


@onready var visual: Polygon2D = $Visual


func _ready() -> void:
	visual.scale = Vector2.ONE * radius / 8.0
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body == owner_character:
		return
	if body is BaseCharacter:
		var character: BaseCharacter = body as BaseCharacter
		character.take_damage(damage)
	queue_free()
