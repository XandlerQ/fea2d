extends Resource
## Stores ordered transition rules for an entity's behavior FSM
class_name BehavioralGraph

#region fields
## Registered behavior state entered at startup
@export var initialStateId: StringName = &""

## Earlier transitions take priority when multiple rules match the current state
@export var transitions: Array[BehavioralTransition] = []
#endregion
