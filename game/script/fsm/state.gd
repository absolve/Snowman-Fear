class_name State
extends Node

var state_machine: Node = null
var actor: Node2D = null
var state_time: float = 0.0


func enter(_message: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func process_update(_delta: float) -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass


func transition_to(target_name: StringName, message: Dictionary = {}) -> void:
	if state_machine == null or not state_machine.has_method("transition_to"):
		push_error("State %s is not attached to a valid StateMachine." % name)
		return
	state_machine.call("transition_to", target_name, message)
