extends StEntityBehaviorBase
## Walks to random points in a square and pauses between walks
class_name StEntityBehaviorWander

const STATE_ID: StringName = &"st_entity_behavior_wander"

#region Signals

#endregion

#region Exports
## Center of the wander square in global coordinates
@export var wanderCenter: Vector2 = Vector2.ZERO
## Distance from the center to each side of the square in pixels
@export var wanderRadius: float = 64.
## Distance from the target at which the entity starts braking, in pixels
@export var arrivalDistance: float = 6.
## Seconds to wait after reaching a destination
@export var waitTime: float = 1.
#endregion

#region State
var _target: Vector2
var _hasTarget: bool = false
var _waitTimer: Timer
#endregion

#region Methods
#region System
func _ready() -> void:
	super._ready()
	_waitTimer = Timer.new()
	_waitTimer.one_shot = true
	_waitTimer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	add_child(_waitTimer)
#endregion

#region Interface
func get_state_id() -> StringName:
	return STATE_ID


func enter(previousStateId: StringName, data: Dictionary = {}) -> void:
	super.enter(previousStateId, data)
	_hasTarget = false
	object.desiredDirection = Vector2.ZERO
	object.desiredRotation = object.rcRef.entity.rotation
	object.desiredLookTarget = Vector2.ZERO
	object.desiredLocomotionStateId = StEntityLocomotionIdle.STATE_ID
	object.desiredRotationStateId = StRotationTargetTHF.STATE_ID


func physics_update(_delta: float) -> void:
	if not _waitTimer.is_stopped():
		return

	if not _hasTarget:
		_target = wanderCenter + Vector2(
			randf_range(-wanderRadius, wanderRadius),
			randf_range(-wanderRadius, wanderRadius)
		)
		_hasTarget = true

	var entity: CharacterBody2D = object.rcRef.entity
	var toTarget: Vector2 = _target - entity.global_position
	if toTarget.length_squared() <= arrivalDistance * arrivalDistance:
		object.desiredDirection = Vector2.ZERO
		object.desiredLocomotionStateId = StEntityLocomotionIdle.STATE_ID
		_hasTarget = false
		if waitTime > 0.:
			_waitTimer.start(waitTime)
		return

	object.desiredDirection = toTarget.normalized()
	object.desiredRotation = entity.rotation + entity.get_angle_to(_target)
	object.desiredLocomotionStateId = StEntityLocomotionWalk.STATE_ID


func exit() -> void:
	_waitTimer.stop()
	super.exit()
#endregion

#region Private

#endregion
#endregion
