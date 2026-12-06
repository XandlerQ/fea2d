@tool
extends Node
## Entity locomotion component.
## Defines entity locomotion state.
## Directly changes the [entity]'s
## [Vector2D velocity] field.
class_name CEntityLocomotion

#region Signals

#endregion

#region Exports
## Collision handling methods
enum CollisionMethod {
	## Move and slide only, the default engine behavior
	MoveAndSlide,
	## Applies force on contact to be able to push objects
	Force,
	## Computes the full collision physics, but applies the impulse to
	## the other object only
	PhysicsTarget,
	## Computes the full collision physics, and applies the impulse to
	## both the entity and the other object
	FullPhysics
}
## Selected response for props, or MoveAndSlide to opt out of all custom responses
@export var collisionMethod: CollisionMethod = CollisionMethod.Force

## Whether to copy the resolved velocity after move_and_slide
## back to the locomotion component
@export var copyMnsVelBack: bool = false

## Force per closing speed
@export var pushForceCoeff: float = 10.
## Maximum pushing force that can be applied
@export var maxPushForce: float = 50000.

## Controlled entity.
@export var entity: Entity = null
## Scene-owned locomotion finite state machine.
@onready var fsm: FSM = get_node_or_null("%LocomotionFSM") as FSM

## Rotation component
@export var rcRef: CEntityRotation = null
#endregion

#region State
## Entity pairs resolved during the current physics tick, shared by all locomotion components
static var _resolvedEntityPairFrame: int = -1
static var _resolvedEntityPairs: Dictionary = {}

## Current velocity.
var velocity: Vector2 = Vector2.ZERO
## Current movement direction (intent)
var direction: Vector2 = Vector2.RIGHT:
	set(dir):
		if dir.length_squared() > 1e-10:
			direction = dir.normalized()
			_lnzDirection = direction
		else:
			direction = dir
	get:
		return direction
## Last non-zero movement direction (intent)
var _lnzDirection: Vector2 = Vector2.RIGHT
#endregion

#region Methods
#region System
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	assert(entity != null, 
		("Entity controlled by CEntityLocomotion must be non null.")
	)
	assert(fsm != null, 
		("Finite State Machine of CEntityLocomotion must be non null.")
	)
	assert(rcRef != null, 
		("Rotation component reference of CEntityLocomotion must be non null.")
	)

	# Register existing component wiring without requiring scene-file changes.
	entity.lcRef = self
	entity.rcRef = rcRef

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	fsm.physics_update(delta)
	var hasCollision: bool = _control_object()
	
	if not hasCollision:
		return

	_handle_collisions()

	# Copy post-move_and_slide velocity
	if copyMnsVelBack:
		velocity = entity.velocity
#endregion

#region Interface
func request_state_change(newStateId: StringName, data: Dictionary = {}) -> void:
	if not fsm or not fsm.state:
		return
	if fsm.state.is_interruptible() or (not fsm.state.is_interruptible() and fsm.state.completed):
		fsm.change_state(fsm.state, newStateId, data)

func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if not entity:
		warnings.append("A controlled Entity is required.")
	if not (get_node_or_null("%LocomotionFSM") is FSM):
		warnings.append("A unique LocomotionFSM child is required.")
	if not rcRef:
		warnings.append("An entity rotation component is required.")
	return warnings
#endregion

#region Private
func _control_object() -> bool:
	entity.velocity = velocity
	return entity.move_and_slide()

func _handle_collisions() -> void:
	if collisionMethod == CollisionMethod.MoveAndSlide:
		return

	var handledIds: Dictionary = {}

	for i in range(entity.get_slide_collision_count()):
		var collision: KinematicCollision2D = entity.get_slide_collision(i)
		var target: Object = collision.get_collider()

		if target is not Entity and target is not RigidBody2D and target is not StaticBody2D:
			continue

		# Entity pairs are deduplicated after a usable response is found
		if target is not Entity:
			var targetId: int = target.get_instance_id()
			if handledIds.has(targetId):
				continue
			handledIds[targetId] = true

		# Create the physics collision object
		var phColInfo: PhysicsCollisionInfo2D = PhysicsCollisionInfo2D.new()
		# Fill from the built-in kinematic collision
		phColInfo.fill_from_kinematic_collision(collision, entity)

		# Fill the source from the owning entity
		if not entity.fill_collision_physics_info(phColInfo, PhysicsCollisionInfo2D.Side.SOURCE):
			continue
		
		# Check if target has a custom method and call it if so
		if target.has_method("fill_collision_physics_info"):
			if target.call("fill_collision_physics_info", phColInfo, PhysicsCollisionInfo2D.Side.TARGET) != true:
				continue
		# Else try the fallback defined in the PhysicsCollisionInfo2D
		elif not phColInfo.fill_from_body(target as PhysicsBody2D, PhysicsCollisionInfo2D.Side.TARGET):
			continue

		# Handle the collision
		_process_physics_collision(phColInfo)

func _process_physics_collision(phCollision: PhysicsCollisionInfo2D) -> bool:
	if phCollision.target is Entity:
		if collisionMethod == CollisionMethod.MoveAndSlide or not is_instance_valid(phCollision.target.lcRef):
			return false
		if phCollision.target.lcRef.collisionMethod == CollisionMethod.MoveAndSlide:
			return false

		var frame: int = Engine.get_physics_frames()
		if _resolvedEntityPairFrame != frame:
			_resolvedEntityPairFrame = frame
			_resolvedEntityPairs.clear()

		var sourceId: int = entity.get_instance_id()
		var targetId: int = phCollision.target.get_instance_id()
		var pairKey: String = "%d/%d" % [mini(sourceId, targetId), maxi(sourceId, targetId)]
		if _resolvedEntityPairs.has(pairKey):
			return false

		var result: PhysicsCollisionResult2D = PhysicsCollisionHandling2D.process_collision(phCollision)
		if not result.resolved:
			return false
		if result.separating and result.posCorrS == Vector2.ZERO and result.posCorrT == Vector2.ZERO:
			return false

		entity.apply_collision_response(result, PhysicsCollisionInfo2D.Side.SOURCE)
		phCollision.target.apply_collision_response(result, PhysicsCollisionInfo2D.Side.TARGET)
		_resolvedEntityPairs[pairKey] = true
		return true

	if collisionMethod == CollisionMethod.Force:
		# Cast to RigidBody
		var target: RigidBody2D = phCollision.target as RigidBody2D

		# Return if it is frozen or if cast failed
		if not target or target.freeze:
			return false

		# Get the push direction
		var pushDir: Vector2 = -phCollision.normal.normalized()
		# Check if moving into the object
		if phCollision.sourceVelocity.dot(pushDir) <= 0.:
			return false

		# Compute collision point velocity of target
		var targetR: Vector2 = phCollision.globalPosition - phCollision.targetCoM
		var targetPVel: Vector2 = phCollision.targetVelocity
		targetPVel += phCollision.targetAngularVelocity * Vector2(-targetR.y, targetR.x)

		var nVelMagn: float = maxf((phCollision.sourceVelocity - targetPVel).dot(pushDir), 0.)
		var fMagn: float = minf(nVelMagn * maxf(pushForceCoeff, 0.), maxf(maxPushForce, 0.))
		
		if fMagn <= 0.:
			return false

		# Apply force
		target.apply_force(fMagn * pushDir, phCollision.globalPosition - target.global_position)
		return true
	else:
		# Cast to physics body
		var target: PhysicsBody2D = phCollision.target as PhysicsBody2D

		# Return if failed
		if not target:
			return false

		# Process the collision
		var result: PhysicsCollisionResult2D = PhysicsCollisionHandling2D.process_collision(phCollision)

		# Separating contacts may still need positional correction by the receiver.
		if not result.resolved:
			return false

		# Apply changes to entity
		if collisionMethod == CollisionMethod.FullPhysics:
			entity.apply_collision_response(result, PhysicsCollisionInfo2D.Side.SOURCE)

		# Let custom objects apply the response to their own movement state.
		if target.has_method("apply_collision_response"):
			target.call("apply_collision_response", result, PhysicsCollisionInfo2D.Side.TARGET)
		# Plain engine bodies retain the direct impulse fallback.
		elif target is RigidBody2D and not result.separating:
			var rigidTarget: RigidBody2D = target as RigidBody2D
			
			if not rigidTarget.freeze:
				var targetCollisionPoint: Vector2 = phCollision.globalPosition - rigidTarget.global_position
				rigidTarget.apply_impulse(result.ImpLinT, targetCollisionPoint)

		return true
#endregion
#endregion
