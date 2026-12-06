extends State
## Base class for states that set an entity's locomotion and rotation intent
class_name StEntityBehaviorBase

#region Signals

#endregion

#region Exports
## Behavior component controlled by this state
@export var object: Node = null
#endregion

#region State

#endregion

#region Methods
#region System
func _ready() -> void:
	assert(object != null,
		("Object controlled by StEntityBehaviorBase must be non null.")
	)
	assert("desiredDirection" in object,
		("Object controlled by StEntityBehaviorBase must have a desiredDirection field.")
	)
	assert("desiredRotation" in object,
		("Object controlled by StEntityBehaviorBase must have a desiredRotation field.")
	)
	assert("desiredLookTarget" in object,
		("Object controlled by StEntityBehaviorBase must have a desiredLookTarget field.")
	)
	assert("desiredLocomotionStateId" in object,
		("Object controlled by StEntityBehaviorBase must have a desiredLocomotionStateId field.")
	)
	assert("desiredRotationStateId" in object,
		("Object controlled by StEntityBehaviorBase must have a desiredRotationStateId field.")
	)
#endregion

#region Interface

#endregion

#region Private

#endregion
#endregion
