extends Node2D


const ENEMY_SCENE: PackedScene = preload("res://scene/character/enemy.tscn")
const MAX_ENEMIES: int = 8
const FIRST_WAVE_ENEMY_COUNT: int = 4
const ENEMIES_PER_WAVE: int = 2
const ENEMY_SPAWN_INTERVAL: float = 0.9
const WAVE_INTERMISSION: float = 5.0
const SPAWN_MARGIN: float = 8.0
const LOTTERY_COST: int = 3
const LOTTERY_INTERACTION_RANGE: float = 150.0


@onready var player: PlayerCharacter = $Player
@onready var weapon_label: Label = $CanvasLayer/WeaponLabel
@onready var backpack_label: Label = $CanvasLayer/BackpackLabel
@onready var health_label: Label = $CanvasLayer/HealthLabel
@onready var wave_label: Label = $CanvasLayer/WaveLabel
@onready var kills_label: Label = $CanvasLayer/KillsLabel
@onready var interaction_label: Label = $CanvasLayer/InteractionLabel
@onready var feedback_label: Label = $CanvasLayer/FeedbackLabel
@onready var score_label: Label = $CanvasLayer/ScoreLabel
@onready var pause_panel: ColorRect = $CanvasLayer/PausePanel
@onready var game_over_panel: ColorRect = $CanvasLayer/GameOverPanel
@onready var game_over_message: Label = $CanvasLayer/GameOverPanel/GameOverDialog/VBoxContainer/ResultLabel
@onready var hud: ArenaHUD = $CanvasLayer
@onready var navigation: GridNavigation = $Navigation
@onready var camera: Camera2D = $Player/Camera2D
@onready var lottery_machine: StaticBody2D = $LotteryMachine

var current_wave: int = 0
var enemies_to_spawn: int = 0
var total_kills: int = 0
var score: int = 0
var enemy_spawn_timer: float = 0.0
var wave_intermission_active: bool = false
var wave_intermission_remaining: float = 0.0
var feedback_remaining: float = 0.0


func _ready() -> void:
	var map_extent: Vector2 = navigation.world_size()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = roundi(map_extent.x)
	camera.limit_bottom = roundi(map_extent.y)

	var blocked_cells: Array[Vector2i] = []
	for x in range(8, 13):
		blocked_cells.append(Vector2i(x, 6))
	for x in range(20, 25):
		blocked_cells.append(Vector2i(x, 11))
	for x in range(24, 27):
		for y in range(5, 8):
			blocked_cells.append(Vector2i(x, y))
	navigation.set_blocked_cells(blocked_cells)
	player.set_navigation(navigation)

	player.acquire_weapon(WeaponCatalog.WeaponType.ICE_SHARD)
	player.acquire_weapon(WeaponCatalog.WeaponType.FROST_CANNON)
	player.current_weapon_index = 0
	player.inventory_changed.connect(_update_inventory_ui)
	player.health_changed.connect(_update_health_ui)
	player.died.connect(_on_player_died)
	hud.pause_requested.connect(_toggle_pause)
	$CanvasLayer/PausePanel/PauseDialog/VBoxContainer/ResumeButton.pressed.connect(
		_resume_game,
	)
	$CanvasLayer/PausePanel/PauseDialog/VBoxContainer/RestartButton.pressed.connect(
		_restart_game,
	)
	$CanvasLayer/PausePanel/PauseDialog/VBoxContainer/MainMenuButton.pressed.connect(
		_return_to_menu,
	)
	$CanvasLayer/GameOverPanel/GameOverDialog/VBoxContainer/RestartButton.pressed.connect(
		_restart_game,
	)
	$CanvasLayer/GameOverPanel/GameOverDialog/VBoxContainer/MainMenuButton.pressed.connect(
		_return_to_menu,
	)
	_update_inventory_ui()
	_update_health_ui(player.health, player.max_health)
	_update_score_ui()
	_start_wave(1)


func _physics_process(delta: float) -> void:
	if player.health <= 0:
		return
	navigation.set_target(player.global_position)
	_update_wave_progress(delta)
	_update_interaction_ui()
	if feedback_remaining > 0.0:
		feedback_remaining -= delta
		if feedback_remaining <= 0.0:
			feedback_label.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and player.health > 0:
		_try_lottery()


func _update_inventory_ui() -> void:
	weapon_label.text = "武器槽位："
	for weapon_index in range(player.weapon_slots.size()):
		var weapon_type: int = player.weapon_slots[weapon_index]
		var weapon_name: String = WeaponCatalog.WEAPONS[weapon_type]["name"]
		var ammo: int = player.weapon_ammo[weapon_type]
		var ammo_text: String = (
			"∞"
			if ammo == 0 and weapon_type == WeaponCatalog.WeaponType.SNOWBALL_GUN
			else str(ammo)
		)
		var marker: String = "  <" if weapon_index == player.current_weapon_index else "  "
		weapon_label.text += "%s%d.%s[%s]" % [marker, weapon_index + 1, weapon_name, ammo_text]

	var item_type: int = player.get_current_item()
	var item_name: String = WeaponCatalog.ITEM_NAMES[item_type]
	var item_count: int = player.backpack_items[item_type]
	backpack_label.text = "背包：%s x%d（Q 切换，F 使用）" % [item_name, item_count]


func _update_health_ui(current_health: int, maximum_health: int) -> void:
	health_label.text = "生命：%d / %d" % [current_health, maximum_health]


func _update_score_ui() -> void:
	score_label.text = "分数：%d" % score


func _update_interaction_ui() -> void:
	var snow_crystals: int = player.backpack_items[WeaponCatalog.ItemType.SNOW_CRYSTAL]
	var is_near_machine: bool = (
		player.global_position.distance_to(lottery_machine.global_position)
		<= LOTTERY_INTERACTION_RANGE
	)
	if is_near_machine:
		interaction_label.text = "按 E 抽奖：雪晶 %d / %d" % [
			snow_crystals,
			LOTTERY_COST,
		]
	else:
		interaction_label.text = "抽奖机：靠近后按 E（雪晶 %d / %d）" % [
			snow_crystals,
			LOTTERY_COST,
		]


func _try_lottery() -> void:
	if player.global_position.distance_to(lottery_machine.global_position) > LOTTERY_INTERACTION_RANGE:
		_show_feedback("距离抽奖机太远。")
		return

	var crystal_type: int = WeaponCatalog.ItemType.SNOW_CRYSTAL
	var crystal_count: int = player.backpack_items[crystal_type]
	if crystal_count < LOTTERY_COST:
		_show_feedback("雪晶不足：需要 %d 个，当前 %d 个。" % [
			LOTTERY_COST,
			crystal_count,
		])
		return

	player.backpack_items[crystal_type] = crystal_count - LOTTERY_COST
	var rewards: Array[int] = [
		WeaponCatalog.ItemType.MEDKIT,
		WeaponCatalog.ItemType.WARM_TEA,
	]
	var reward_type: int = rewards.pick_random()
	player.add_item(reward_type)
	_show_feedback("抽奖获得：%s！" % WeaponCatalog.ITEM_NAMES[reward_type])


func _show_feedback(message: String) -> void:
	feedback_label.text = message
	feedback_remaining = 2.5


func _spawn_enemy_outside_view() -> bool:
	var viewport_size: Vector2 = get_viewport_rect().size
	var visible_area: Rect2 = Rect2(
		camera.global_position - viewport_size * 0.5,
		viewport_size,
	).grow(SPAWN_MARGIN)
	var spawn_cells: Array[Vector2i] = []
	for x in range(navigation.grid_size.x):
		for y in range(navigation.grid_size.y):
			var cell: Vector2i = Vector2i(x, y)
			if visible_area.has_point(navigation.cell_to_world(cell)):
				continue
			if navigation.is_cell_available(cell):
				spawn_cells.append(cell)

	if spawn_cells.is_empty():
		return false

	var wave_index: int = current_wave - 1
	var enemy: SnowmanEnemy = ENEMY_SCENE.instantiate()
	enemy.navigation = navigation
	enemy.target = player
	enemy.max_health = 3 + floori(float(wave_index) / 3.0)
	enemy.move_speed = minf(120.0 + wave_index * 5.0, 175.0)
	enemy.contact_damage = 10 + floori(float(wave_index) / 3.0) * 2
	enemy.attack_interval = maxf(1.0 - wave_index * 0.04, 0.55)
	enemy.died.connect(_on_enemy_died)
	enemy.global_position = navigation.cell_to_world(
		spawn_cells[randi_range(0, spawn_cells.size() - 1)],
	)
	add_child(enemy)
	return true


func _start_wave(wave_number: int) -> void:
	current_wave = wave_number
	enemies_to_spawn = FIRST_WAVE_ENEMY_COUNT + (
		(wave_number - 1) * ENEMIES_PER_WAVE
	)
	enemy_spawn_timer = 0.0
	wave_intermission_active = false
	wave_intermission_remaining = 0.0
	_update_wave_ui()


func _update_wave_progress(delta: float) -> void:
	var active_enemy_count: int = get_tree().get_nodes_in_group("enemies").size()
	if enemies_to_spawn > 0:
		enemy_spawn_timer -= delta
		if enemy_spawn_timer <= 0.0:
			if active_enemy_count >= MAX_ENEMIES:
				enemy_spawn_timer = 0.25
			elif _spawn_enemy_outside_view():
				enemies_to_spawn -= 1
				enemy_spawn_timer = maxf(
					ENEMY_SPAWN_INTERVAL - (current_wave - 1) * 0.04,
					0.4,
				)
			else:
				enemy_spawn_timer = 0.25
		_update_wave_ui()
		return

	if active_enemy_count > 0:
		_update_wave_ui()
		return

	if not wave_intermission_active:
		wave_intermission_active = true
		wave_intermission_remaining = WAVE_INTERMISSION
	else:
		wave_intermission_remaining -= delta
		if wave_intermission_remaining <= 0.0:
			_start_wave(current_wave + 1)
			return
	_update_wave_ui()


func _update_wave_ui() -> void:
	var remaining_enemies: int = enemies_to_spawn + get_tree().get_nodes_in_group("enemies").size()
	if wave_intermission_active:
		wave_label.text = "第 %d 波完成，下一波 %.0f 秒后开始" % [
			current_wave,
			ceilf(wave_intermission_remaining),
		]
	else:
		wave_label.text = "第 %d 波    剩余敌人：%d" % [
			current_wave,
			remaining_enemies,
		]
	kills_label.text = "击杀：%d" % total_kills


func _on_enemy_died() -> void:
	total_kills += 1
	score += 100
	_update_wave_ui()
	_update_score_ui()


func _toggle_pause() -> void:
	if player.health <= 0:
		return
	var should_pause: bool = not get_tree().paused
	get_tree().paused = should_pause
	pause_panel.visible = should_pause
	if should_pause:
		$CanvasLayer/PausePanel/PauseDialog/VBoxContainer/ResumeButton.grab_focus()


func _resume_game() -> void:
	pause_panel.hide()
	get_tree().paused = false


func _on_player_died() -> void:
	pause_panel.hide()
	game_over_message.text = "到达第 %d 波\n击败雪人：%d    得分：%d" % [
		current_wave,
		total_kills,
		score,
	]
	game_over_panel.show()
	get_tree().paused = true
	$CanvasLayer/GameOverPanel/GameOverDialog/VBoxContainer/RestartButton.grab_focus()


func _restart_game() -> void:
	get_tree().paused = false
	var scene_error: Error = get_tree().change_scene_to_file("res://scene/level/arena.tscn")
	if scene_error != OK:
		push_error("Unable to restart the arena: %s" % error_string(scene_error))


func _return_to_menu() -> void:
	get_tree().paused = false
	var scene_error: Error = get_tree().change_scene_to_file("res://scene/main.tscn")
	if scene_error != OK:
		push_error("Unable to return to the welcome screen: %s" % error_string(scene_error))
