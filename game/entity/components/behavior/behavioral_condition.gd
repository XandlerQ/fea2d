@abstract
extends Resource
## Defines a reusable behavior test that leaves the observer unchanged
class_name BehavioralCondition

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
## Returns whether the supplied observer satisfies this condition
@abstract func evaluate(behavior: CEntityBehavior) -> bool
#endregion

#region Private

#endregion
#endregion
