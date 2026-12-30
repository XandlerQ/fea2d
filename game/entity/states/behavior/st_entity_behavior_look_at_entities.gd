extends StEntityBehaviorBase
## Stops walking and faces the nearest visible entity
class_name StEntityBehaviorLookAtEntities

## Registered behavior graph identifier
const STATE_ID: StringName = &"st_entity_behavior_look_at_entities"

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
## Identifies this state to the behavior FSM
func get_state_id() -> StringName:
	return STATE_ID

## Brakes the observer and enables angle tracking
func enter(previousStateId: StringName, data: Dictionary = {}) -> void:
	super.enter(previousStateId, data)

	object.desiredDirection = Vector2.ZERO
	object.desiredLocomotionStateId = StEntityLocomotionIdle.STATE_ID
	object.desiredRotationStateId = StRotationTargetTHF.STATE_ID
	object.desiredRotation = object.rcRef.entity.rotation

## Rechecks distance each physics tick so a closer entity can take priority
func physics_update(_delta: float) -> void:
	# Observer's current sight information
	var perception: CEntityPerception = object.perceptionRef
	if not perception:
		return

	# Observer used for distance and facing
	var observer: Node2D = object.rcRef.entity
	# Closest valid target found so far
	var target: Node2D = null
	# Squared distance avoids a square root per candidate
	var bestDistanceSquared: float = INF

	for candidate: Entity in perception.entities_in_sight():
		# Distance between entity origins in world space
		var distanceSquared: float = observer.global_position.distance_squared_to(candidate.global_position)
		if distanceSquared < bestDistanceSquared:
			bestDistanceSquared = distanceSquared
			target = candidate

	if not target:
		return

	# Use the same angle convention as Wander
	object.desiredLookTarget = target.global_position
	object.desiredRotation = observer.rotation + observer.get_angle_to(target.global_position)
#endregion

#region Private

#endregion
#endregion
