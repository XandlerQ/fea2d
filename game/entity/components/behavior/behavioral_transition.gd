extends Resource
## Describes a conditional transition between two behavior states
class_name BehavioralTransition

#region fields
## Behavior state from which this transition can fire
@export var fromStateId: StringName = &""
## Rule evaluated for the observing entity
@export var condition: BehavioralCondition = null
## Behavior state requested when the condition passes
@export var toStateId: StringName = &""
#endregion
