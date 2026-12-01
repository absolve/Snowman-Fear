class_name SnowmanEnemy
extends BaseCharacter


const INVALID_CELL: Vector2i = Vector2i(-1, -1)
const ACCESSORY_PICKUP_SCENE: PackedScene = preload(
	"res://scene/character/accessory_pickup.tscn"
)


var navigation: GridNavigation
var target: PlayerCharacter
var target_cell: Vector2i = INVALID_CELL
var attack_cooldown: float = 0.0

@export var contact_damage: int = 10
@export var attack_interval: float = 1.0
@export var contact_attack_range: float = 62.0
@export_range(0.0, 1.0, 0.01) var accessory_drop_chance: float = 0.25


func _ready() -> void:
	super._ready()
	add_to_group("enemies")
	died.connect(_on_died)
	if navigation == null:
		push_error("SnowmanEnemy requires a GridNavigation instance.")
		return
	if not navigation.register_occupant(self, global_position):
		push_warning("SnowmanEnemy could not reserve its spawn cell.")
		queue_free()


func _physics_process(delta: float) -> void:
	if navigation == null or health <= 0:
		return
	attack_cooldown = maxf(attack_cooldown - delta, 0.0)
	if _try_contact_attack():
		return

	var current_cell: Vector2i = navigation.occupant_cells.get(self, INVALID_CELL)
	if current_cell == INVALID_CELL:
		return
	if target_cell == INVALID_CELL:
		target_cell = navigation.next_cell_toward_target(current_cell, self)
		if target_cell == INVALID_CELL or not navigation.reserve_cell(self, target_cell):
			target_cell = INVALID_CELL
			velocity = Vector2.ZERO
			return

	var target_position: Vector2 = navigation.cell_to_world(target_cell)
	var offset: Vector2 = target_position - global_position
	var step: Vector2 = offset.normalized() * minf(offset.length(), move_speed * delta)
	var collision: KinematicCollision2D = move_and_collide(step)
	if collision != null:
		navigation.release_reservation(self, target_cell)
		target_cell = INVALID_CELL
		return

	if offset.length() <= move_speed * delta:
		global_position = target_position
		if navigation.arrive_at_cell(self, target_cell):
			target_cell = INVALID_CELL
		else:
			navigation.release_reservation(self, target_cell)
			target_cell = INVALID_CELL


func _try_contact_attack() -> bool:
	if target == null or not is_instance_valid(target) or target.health <= 0:
		return false
	if global_position.distance_to(target.global_position) > contact_attack_range:
		return false

	velocity = Vector2.ZERO
	if attack_cooldown <= 0.0:
		target.take_damage(contact_damage)
		attack_cooldown = attack_interval
	return true


func _on_died() -> void:
	set_physics_process(false)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	if navigation != null:
		navigation.unregister_occupant(self)
	_drop_accessory()

	var tween: Tween = create_tween()
	tween.tween_property($Visual, "scale", Vector2.ZERO, 0.18)
	tween.tween_callback(queue_free)


func _drop_accessory() -> void:
	if randf() >= accessory_drop_chance:
		return

	var pickup: AccessoryPickup = ACCESSORY_PICKUP_SCENE.instantiate()
	var drop_position: Vector2 = global_position
	get_tree().current_scene.add_child(pickup)
	pickup.global_position = drop_position


func _exit_tree() -> void:
	if navigation != null:
		navigation.unregister_occupant(self)
