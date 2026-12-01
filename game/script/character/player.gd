class_name PlayerCharacter
extends BaseCharacter


signal inventory_changed


const PROJECTILE_SCENE: PackedScene = preload(
	"res://scene/character/snowball_projectile.tscn"
)


var weapon_slots: Array[int] = [WeaponCatalog.WeaponType.SNOWBALL_GUN]
var weapon_ammo: Dictionary = {
	WeaponCatalog.WeaponType.SNOWBALL_GUN: 0,
	WeaponCatalog.WeaponType.ICE_SHARD: 24,
	WeaponCatalog.WeaponType.FROST_CANNON: 8,
}
var backpack_items: Dictionary = {
	WeaponCatalog.ItemType.MEDKIT: 1,
	WeaponCatalog.ItemType.WARM_TEA: 1,
	WeaponCatalog.ItemType.SNOW_CRYSTAL: 0,
}
var current_weapon_index: int = 0
var current_item_index: int = 0
var last_facing: Vector2 = Vector2.RIGHT
var shot_cooldown: float = 0.0
var tea_speed_bonus_remaining: float = 0.0
var navigation: GridNavigation


func get_move_direction() -> Vector2:
	return Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down",
	)


func move_character(direction: Vector2) -> void:
	var movement_direction: Vector2 = direction.limit_length(1.0)
	if not movement_direction.is_zero_approx():
		rotation = movement_direction.angle()
	var speed_multiplier: float = 1.25 if tea_speed_bonus_remaining > 0.0 else 1.0
	velocity = movement_direction * move_speed * speed_multiplier
	move_and_slide()


func _ready() -> void:
	super._ready()
	inventory_changed.emit()


func set_navigation(grid_navigation: GridNavigation) -> void:
	navigation = grid_navigation
	if not navigation.register_occupant(self, global_position):
		push_error("Player could not reserve its starting grid cell.")
	navigation.set_target(global_position)


func _physics_process(delta: float) -> void:
	shot_cooldown = maxf(shot_cooldown - delta, 0.0)
	tea_speed_bonus_remaining = maxf(tea_speed_bonus_remaining - delta, 0.0)
	if navigation != null:
		navigation.update_occupant(self, global_position)

	var movement_direction: Vector2 = get_move_direction()
	if not movement_direction.is_zero_approx():
		last_facing = movement_direction.normalized()

	if Input.is_action_just_pressed("switch_weapon"):
		switch_weapon(1)
	elif Input.is_action_just_pressed("cycle_item"):
		cycle_item()
	elif Input.is_action_just_pressed("use_item"):
		use_selected_item()

	if Input.is_action_pressed("shoot"):
		fire_current_weapon()


func get_current_weapon() -> int:
	return weapon_slots[current_weapon_index]


func get_current_weapon_name() -> String:
	return WeaponCatalog.WEAPONS[get_current_weapon()]["name"]


func get_current_item() -> int:
	return WeaponCatalog.ITEM_TYPES[current_item_index]


func switch_weapon(direction: int) -> void:
	if weapon_slots.size() < 2:
		return
	current_weapon_index = wrapi(
		current_weapon_index + direction,
		0,
		weapon_slots.size(),
	)
	inventory_changed.emit()


func cycle_item() -> void:
	current_item_index = wrapi(
		current_item_index + 1,
		0,
		WeaponCatalog.ITEM_TYPES.size(),
	)
	inventory_changed.emit()


func use_selected_item() -> void:
	var item_type: int = get_current_item()
	if backpack_items[item_type] <= 0:
		return

	match item_type:
		WeaponCatalog.ItemType.MEDKIT:
			if not heal(30):
				return
		WeaponCatalog.ItemType.WARM_TEA:
			tea_speed_bonus_remaining = 8.0
		WeaponCatalog.ItemType.SNOW_CRYSTAL:
			return

	backpack_items[item_type] -= 1
	inventory_changed.emit()


func acquire_weapon(weapon_type: int) -> void:
	if weapon_type in weapon_slots:
		inventory_changed.emit()
		return
	weapon_slots.append(weapon_type)
	current_weapon_index = weapon_slots.size() - 1
	inventory_changed.emit()


func add_item(item_type: int, amount: int = 1) -> void:
	backpack_items[item_type] = backpack_items.get(item_type, 0) + amount
	inventory_changed.emit()


func fire_current_weapon() -> void:
	if shot_cooldown > 0.0:
		return

	var weapon_type: int = get_current_weapon()
	var weapon_data: Dictionary = WeaponCatalog.WEAPONS[weapon_type]
	var ammo: int = weapon_ammo[weapon_type]
	if weapon_type != WeaponCatalog.WeaponType.SNOWBALL_GUN and ammo <= 0:
		switch_weapon(1)
		return

	shot_cooldown = float(weapon_data["fire_rate"])
	if weapon_type != WeaponCatalog.WeaponType.SNOWBALL_GUN:
		weapon_ammo[weapon_type] = ammo - 1

	var pellet_count: int = int(weapon_data["pellets"])
	var spread_step: float = 12.0
	for pellet_index in range(pellet_count):
		var angle_offset: float = 0.0
		if pellet_count > 1:
			angle_offset = (
				float(pellet_index - (pellet_count / 2))
				* deg_to_rad(spread_step)
			)
		var projectile_direction: Vector2 = last_facing.rotated(angle_offset)
		var projectile: SnowballProjectile = PROJECTILE_SCENE.instantiate()
		projectile.owner_character = self
		projectile.direction = projectile_direction
		projectile.speed = float(weapon_data["projectile_speed"])
		projectile.damage = int(weapon_data["damage"])
		projectile.radius = float(weapon_data["projectile_size"])
		projectile.global_position = global_position + projectile_direction * 28.0
		get_tree().current_scene.add_child(projectile)

	inventory_changed.emit()


func _exit_tree() -> void:
	if navigation != null:
		navigation.unregister_occupant(self)
