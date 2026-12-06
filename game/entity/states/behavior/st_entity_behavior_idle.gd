extends StEntityBehaviorBase
## Idle behavior state, stand still, no rotation
class_name StEntityBehaviorIdle

const STATE_ID: StringName = &"st_entity_behavior_idle"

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


func enter(previousStateId: StringName, data: Dictionary = {}) -> void:
	super.enter(previousStateId, data)

	object.desiredDirection = Vector2.ZERO
	object.desiredRotation = object.rcRef.entity.rotation
	object.desiredLookTarget = Vector2.ZERO
	object.desiredLocomotionStateId = StEntityLocomotionIdle.STATE_ID
	object.desiredRotationStateId = StRotationTargetTHF.STATE_ID
#endregion

#region Private

#endregion
#endregion
