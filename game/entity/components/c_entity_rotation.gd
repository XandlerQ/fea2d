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
## Last physics tick in which pending torque was transferred for integration
var _torqueFrame: int = -1
## Sum of torques applied this tick, ready for rotation on the next tick
var _pendingTorque: float = 0.
## Previous tick net torque, cleared after updating angular velocity and rotation
var _accumulatedTorque: float = 0.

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

	fsm.manuallyDriven = true

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	fsm.physics_update(delta)
	integrate_torque(delta)
	_control_object()
#endregion

#region Interface
## Accumulates the torque from a force applied at a world-space offset from the origin
func apply_force_torque(force: Vector2, pos: Vector2) -> void:
	if entity is not Entity:
		return

	_update_torque_frame()
	var r: Vector2 = pos - (entity.to_global(entity.com) - entity.global_position)
	_pendingTorque += VectorMath.cross_2d(r, force)

## Applies the angular part of an impulse at a world-space offset from the origin
func apply_angular_impulse(impulse: Vector2, pos: Vector2) -> void:
	if entity is not Entity:
		return

	var r: Vector2 = pos - (entity.to_global(entity.com) - entity.global_position)
	angularVelocity += VectorMath.cross_2d(r, impulse) * maxf(entity.invInertia, 0.)

## Applies the additional angular motion after the rotation state updates
func integrate_torque(delta: float) -> void:
	if entity is not Entity:
		return

	_update_torque_frame()
	var dAngVel: float = _accumulatedTorque * maxf(entity.invInertia, 0.) * delta
	angularVelocity += dAngVel
	rotation += dAngVel * delta
	_accumulatedTorque = 0.

## Applies the angular velocity change computed by the collision solver
func apply_collision_response(result: PhysicsCollisionResult2D, side: PhysicsCollisionInfo2D.Side) -> void:
	if not result or not result.resolved or result.separating:
		return

	if side == PhysicsCollisionInfo2D.Side.SOURCE:
		angularVelocity += result.dAngVelS
	else:
		angularVelocity += result.dAngVelT

func request_state_change(newStateId: StringName, data: Dictionary = {}) -> bool:
	if not fsm or not fsm.state:
		return false

	if fsm.state.is_interruptible() or fsm.state.completed:
		fsm.change_state(fsm.state, newStateId, data)

	return fsm.get_state_id() == newStateId

func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if not entity:
		warnings.append("A controlled CharacterBody2D is required.")
	if not (get_node_or_null("%RotationFSM") is FSM):
		warnings.append("A unique RotationFSM child is required.")
	return warnings
#endregion

#region Private
func _update_torque_frame() -> void:
	var frame: int = Engine.get_physics_frames()
	if frame == _torqueFrame:
		return

	_torqueFrame = frame
	_accumulatedTorque = _pendingTorque
	_pendingTorque = 0.

func _control_object() -> void:
	entity.rotation = rotation
#endregion
#endregion
