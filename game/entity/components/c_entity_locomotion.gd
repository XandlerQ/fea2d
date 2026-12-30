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
## For entity pairs Force takes priority and FullPhysics requires both entities
@export var collisionMethod: CollisionMethod = CollisionMethod.Force

## Whether to copy the resolved velocity after move_and_slide
## back to the locomotion component
@export var copyMnsVelBack: bool = false

## Force per closing speed
@export var pushForceCoeff: float = 20.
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

## Last physics tick in which pending force was transferred for integration
var _forceFrame: int = -1
## Sum of forces applied this tick, ready for locomotion on the next tick
var _pendingForce: Vector2 = Vector2.ZERO
## Previous tick net force, cleared after updating linear velocity
var _accumulatedForce: Vector2 = Vector2.ZERO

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

	fsm.manuallyDriven = true

	# Register existing component wiring without requiring scene-file changes.
	entity.lcRef = self
	entity.rcRef = rcRef

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	fsm.physics_update(delta)
	integrate_forces(delta)
	var hasCollision: bool = _control_object()
	
	if not hasCollision:
		return

	_handle_collisions()

	# Copy post-move_and_slide velocity
	if copyMnsVelBack:
		velocity = entity.velocity
#endregion

#region Interface
## Applies a force through the center of mass for one physics tick
func apply_central_force(force: Vector2) -> void:
	_update_force_frame()
	_pendingForce += force

## Applies an instantaneous impulse through the center of mass
func apply_central_impulse(impulse: Vector2) -> void:
	velocity += impulse * maxf(entity.invMass, 0.)
	entity.velocity = velocity

## Integrates the previous tick's force after the locomotion state updates
func integrate_forces(delta: float) -> void:
	_update_force_frame()
	velocity += _accumulatedForce * maxf(entity.invMass, 0.) * delta
	_accumulatedForce = Vector2.ZERO

## Applies positional correction and the linear velocity change from the collision solver
func apply_collision_response(result: PhysicsCollisionResult2D, side: PhysicsCollisionInfo2D.Side = PhysicsCollisionInfo2D.Side.TARGET) -> void:
	if not result or not result.resolved:
		return

	if side == PhysicsCollisionInfo2D.Side.SOURCE:
		entity.global_position += result.posCorrS

		if not result.separating:
			velocity += result.dVelS

	else:
		entity.global_position += result.posCorrT

		if not result.separating:
			velocity += result.dVelT

	entity.velocity = velocity

func request_state_change(newStateId: StringName, data: Dictionary = {}) -> bool:
	if not fsm or not fsm.state:
		return false

	if fsm.state.is_interruptible() or fsm.state.completed:
		fsm.change_state(fsm.state, newStateId, data)

	return fsm.get_state_id() == newStateId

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
func _update_force_frame() -> void:
	var frame: int = Engine.get_physics_frames()
	if frame == _forceFrame:
		return

	_forceFrame = frame
	_accumulatedForce = _pendingForce
	_pendingForce = Vector2.ZERO

func _control_object() -> bool:
	entity.velocity = velocity
	return entity.move_and_slide()

func _handle_collisions() -> void:
	var handledIds: Dictionary = {}

	for i in range(entity.get_slide_collision_count()):
		var collision: KinematicCollision2D = entity.get_slide_collision(i)
		var target: Object = collision.get_collider()

		if target is not Entity and target is not RigidBody2D and target is not StaticBody2D:
			continue

		# Entity pairs are deduplicated after a usable response is found
		if target is not Entity:
			if collisionMethod == CollisionMethod.MoveAndSlide:
				continue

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
		# Either entity can request a push, even if the other uses MoveAndSlide
		var other: Entity = phCollision.target as Entity
		var otherMethod: CollisionMethod = other.lcRef.collisionMethod
		var useForce: bool = collisionMethod == CollisionMethod.Force or otherMethod == CollisionMethod.Force
		var useImpulse: bool = collisionMethod == CollisionMethod.FullPhysics and otherMethod == CollisionMethod.FullPhysics
		if not useForce and not useImpulse:
			return false

		# Both entities can report the same contact during a physics tick
		var frame: int = Engine.get_physics_frames()
		if _resolvedEntityPairFrame != frame:
			_resolvedEntityPairFrame = frame
			_resolvedEntityPairs.clear()

		var sourceId: int = entity.get_instance_id()
		var targetId: int = phCollision.target.get_instance_id()
		var pairKey: String = "%d/%d" % [mini(sourceId, targetId), maxi(sourceId, targetId)]
		if _resolvedEntityPairs.has(pairKey):
			return false

		if useForce:
			# Use the geometric mean of the coefficients and the lower force limit
			var coeff: float = sqrt(maxf(pushForceCoeff, 0.) * maxf(other.lcRef.pushForceCoeff, 0.))
			var maxForce: float = minf(maxPushForce, other.lcRef.maxPushForce)
			var force: Vector2 = PhysicsCollisionHandling2D.compute_push_force(phCollision, coeff, maxForce)
			if force == Vector2.ZERO:
				return false

			# Apply equal and opposite forces at the same collision point
			entity.apply_force(-force, phCollision.globalPosition - entity.global_position)
			other.apply_force(force, phCollision.globalPosition - other.global_position)
		else:
			var result: PhysicsCollisionResult2D = PhysicsCollisionHandling2D.process_collision(phCollision)
			if not result.resolved:
				return false
			if result.separating and result.posCorrS == Vector2.ZERO and result.posCorrT == Vector2.ZERO:
				return false

			entity.apply_collision_response(result, PhysicsCollisionInfo2D.Side.SOURCE)
			other.apply_collision_response(result, PhysicsCollisionInfo2D.Side.TARGET)

		# Only mark the pair after a contact produces a response
		_resolvedEntityPairs[pairKey] = true
		return true

	if collisionMethod == CollisionMethod.Force:
		# Cast to RigidBody
		var target: RigidBody2D = phCollision.target as RigidBody2D

		# Return if it is frozen or if cast failed
		if not target or target.freeze:
			return false

		# Only the rigid body receives the pushing force
		var force: Vector2 = PhysicsCollisionHandling2D.compute_push_force(
			phCollision, pushForceCoeff, maxPushForce, true
		)
		if force == Vector2.ZERO:
			return false

		target.apply_force(force, phCollision.globalPosition - target.global_position)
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
