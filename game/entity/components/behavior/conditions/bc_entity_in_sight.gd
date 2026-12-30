extends BehavioralCondition
## Tests whether the observer sees another entity or has an empty sight area
class_name BCEntityInSight

#region fields
## Set to false to require an empty sight area
@export var expectedVisible: bool = true
#endregion

## Requires perception for both the visible and empty cases
func evaluate(behavior: CEntityBehavior) -> bool:
	if not behavior.perceptionRef:
		return false

	return behavior.perceptionRef.entities_in_sight().is_empty() != expectedVisible
