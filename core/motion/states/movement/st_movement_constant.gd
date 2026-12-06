extends StMovementBase
class_name StMovementConstant

const STATE_ID: StringName = &"st_movement_constant"

#region Signals

#endregion

#region Exports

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
	# Update position
	object.position += delta * object.velocity
	pass
#endregion

#region Private

#endregion
#endregion
