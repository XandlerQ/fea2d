extends StEntityLocomotionBase
class_name StEntityLocomotionIdle

const STATE_ID: StringName = &"st_entity_locomotion_idle"

#region Signals

#endregion

#region Exports
## Friction
@export var friction: float = 460.
#endregion

#region State

#endregion

#region Methods
#region System

#endregion

#region Interface
func get_state_id() -> StringName:
	return STATE_ID

func physics_update(delta: float) -> void:
	# Decelerate due to friction
	object.velocity = _decelerate(object.velocity, friction, delta)
#endregion

#region Private

#endregion
#endregion
