extends StEntityLocomotionBase
class_name StEntityLocomotionWalk

const STATE_ID: StringName = &"st_entity_locomotion_walk"

#region Signals

#endregion

#region Exports
## Friction
@export var friction: float = 460.
## Acceleration
@export var acceleration: float = 420.
## Max velocity magnitude
@export var targetMagnitude: float = 80.
#endregion

#region State
## Walking intensity: a given fraction of target velicty
## magnitude to use
var intensity: float = 1.
#endregion

#region Methods
#region System
func enter(_previousStateId: StringName, _data: Dictionary = {}) -> void:
	# Reset intensity on enter
	intensity = 1.
#endregion

#region Interface
func get_state_id() -> StringName:
	return STATE_ID

func physics_update(delta: float) -> void:
	# Accelerate in the desired direction
	object.velocity = _accelerate(object.velocity, acceleration, friction, object.direction, intensity * targetMagnitude, delta)
#endregion

#region Private

#endregion
#endregion
