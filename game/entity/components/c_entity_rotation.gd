@tool
extends Node
# Entity rotation component.
# Defines entity rotaiion state.
# Directly changes the [entity]'s
# [float rotation] field.
class_name CEntityRotation

#region Signals

#endregion

#region Exports
## Controlled entity
@export var entity: CharacterBody2D = null
## Scene-owned rotation finite state machine.
@onready var fsm: FSM = get_node_or_null("%RotationFSM") as FSM
#endregion

#region State
## Current rotation
var rotation: float = 0.
## Target rotation
var targetRotation: float = 0.
## Current angular velocity
var angularVelocity: float = 0.
## Target global point
var globTarget: Vector2 = Vector2.ZERO
#endregion

#region Methods
#region System
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	assert(entity != null,
		("CharacterBody2D controlled by CEntityRotation must be non null.")
	)
	assert(fsm != null,
		("Finite State Machine of CEntityRotation must be non null.")
	)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	fsm.physics_update(delta)
	_control_object()
#endregion

#region Interface
func request_state_change(newStateId: StringName, data: Dictionary = {}) -> void:
	if not fsm or not fsm.state:
		return
	if fsm.state.is_interruptible() or (not fsm.state.is_interruptible() and fsm.state.completed):
		fsm.change_state(fsm.state, newStateId, data)

func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if not entity:
		warnings.append("A controlled CharacterBody2D is required.")
	if not (get_node_or_null("%RotationFSM") is FSM):
		warnings.append("A unique RotationFSM child is required.")
	return warnings
#endregion

#region Private
func _control_object() -> void:
	entity.rotation = rotation
#endregion
#endregion
