class_name StateMachine
extends Node

signal state_changed(from_state: StringName, to_state: StringName)

@export var actor: Node2D = null
@export var actor_path: NodePath = NodePath("..")
@export var initial_state: StringName = &""
@export var autostart: bool = true

var states: Dictionary[StringName, State] = {}
var current_state: State = null
var enabled: bool = true
var last_state: StringName = &""


func start(state_name: StringName = &"") -> void:
	if current_state != null:
		return

	var target_state: StringName = state_name if state_name != &"" else initial_state
	if target_state != &"" and not has_state(target_state):
		push_error("StateMachine %s: initial state '%s' was not found." % [name, target_state])
		return

	if target_state == &"":
		for child: Node in get_children():
			var child_state: State = child as State
			if child_state != null:
				target_state = child_state.name
				break

	if target_state != &"":
		transition_to(target_state)


func register_state(state: State) -> void:
	var key: StringName = _state_key(state.name)
	if states.has(key):
		push_error("StateMachine %s: duplicate state '%s'." % [name, state.name])
		return

	states[key] = state
	state.state_machine = self
	state.actor = actor
	state.state_time = 0.0


func has_state(state_name: StringName) -> bool:
	return states.has(_state_key(state_name))


func transition_to(state_name: StringName, message: Dictionary = {}) -> void:
	var key: StringName = _state_key(state_name)
	if not states.has(key):
		push_error("StateMachine %s: state '%s' was not found." % [name, state_name])
		return

	var next_state: State = states[key]
	if next_state == current_state:
		current_state.exit()
		current_state.state_time = 0.0
		current_state.enter(message)
		state_changed.emit(last_state, next_state.name)
		return

	last_state = current_state.name if current_state != null else &""
	if current_state != null:
		current_state.exit()

	current_state = next_state
	current_state.state_time = 0.0
	current_state.enter(message)
	state_changed.emit(last_state, next_state.name)


func send_event(method_name: StringName, argument: Variant = null) -> void:
	if current_state == null:
		return
	if not current_state.has_method(method_name):
		push_warning("StateMachine %s: current state has no method '%s'." % [name, method_name])
		return

	if argument == null:
		current_state.call(method_name)
	else:
		current_state.call(method_name, argument)


func get_current_state() -> State:
	return current_state


func current_name() -> StringName:
	return current_state.name if current_state != null else &""


func _state_key(state_name: StringName) -> StringName:
	return StringName(str(state_name).to_lower())


func _ready() -> void:
	var resolved_actor: Node2D = actor
	if resolved_actor == null and not actor_path.is_empty():
		resolved_actor = get_node_or_null(actor_path) as Node2D
	if resolved_actor == null:
		resolved_actor = get_parent() as Node2D
	if resolved_actor == null:
		push_error("StateMachine %s requires a Node2D actor." % name)
		return

	actor = resolved_actor
	for child: Node in get_children():
		var child_state: State = child as State
		if child_state != null:
			register_state(child_state)

	if autostart:
		# Wait until the actor's _ready() has initialized its onready references.
		call_deferred("start")


func _physics_process(delta: float) -> void:
	if not enabled or current_state == null:
		return
	current_state.state_time += delta
	current_state.physics_update(delta)


func _process(delta: float) -> void:
	if not enabled or current_state == null:
		return
	current_state.process_update(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or current_state == null:
		return
	current_state.handle_input(event)
