extends CharacterBody2D
class_name Entity

#region Signals

#endregion

#region Exports
@onready var hurtbox: Hurtbox2D = get_node_or_null("Hurtbox2D") as Hurtbox2D
## Physics state providers, registered by the locomotion component at startup.
var lcRef: CEntityLocomotion = null
var rcRef: CEntityRotation = null
## Inverse mass
@export var invMass: float = 1.
## Inverse inertia (of a uniform disk with unit mass and radius of 8px by default)
@export var invInertia: float = 1. / 32.

## Local center of mass coordinate
@export var com: Vector2 = Vector2.ZERO

## Restitution for collision handling
@export var restitution: float = 1.
## Friction for collision handling
@export var friction: float = 0.
#endregion

#region State

#endregion

#region Methods
#region System
func _ready() -> void:
	assert(lcRef != null,
		("Locomotion component reference of Entity must be non null.")
	)
	assert(rcRef != null,
		("Rotation component reference of Entity must be non null.")
	)

	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	if hurtbox and not hurtbox.collision_impact_received_pcr2d.is_connected(_on_hurtbox_collision_impact_received_pcr2d):
		hurtbox.collision_impact_received_pcr2d.connect(_on_hurtbox_collision_impact_received_pcr2d)
#endregion

#region Interface
## Applies a force at a world-space offset from the entity origin for one physics tick
func apply_force(force: Vector2, pos: Vector2 = Vector2.ZERO) -> void:
	lcRef.apply_central_force(force)
	rcRef.apply_force_torque(force, pos)

## Applies a force through the center of mass for one physics tick
func apply_central_force(force: Vector2) -> void:
	lcRef.apply_central_force(force)

## Applies an instantaneous impulse at a world-space offset from the entity origin
func apply_impulse(impulse: Vector2, pos: Vector2 = Vector2.ZERO) -> void:
	lcRef.apply_central_impulse(impulse)
	rcRef.apply_angular_impulse(impulse, pos)

## Applies an instantaneous impulse through the center of mass
func apply_central_impulse(impulse: Vector2) -> void:
	lcRef.apply_central_impulse(impulse)

## Integrates the previous tick's force after the locomotion state updates
func integrate_forces(delta: float) -> void:
	lcRef.integrate_forces(delta)

## Applies the additional angular motion after the rotation state updates
func integrate_torque(delta: float) -> void:
	rcRef.integrate_torque(delta)

## Applies the physics collision to the correct properties
func apply_collision_response(result: PhysicsCollisionResult2D, side: PhysicsCollisionInfo2D.Side = PhysicsCollisionInfo2D.Side.TARGET) -> void:
	lcRef.apply_collision_response(result, side)
	rcRef.apply_collision_response(result, side)

## A custom method that fills PhysicsCollisionInfo2D according to the
## Entity class dynamics
func fill_collision_physics_info(info: PhysicsCollisionInfo2D, side: PhysicsCollisionInfo2D.Side) -> bool:
	# Clear
	info.clear_physics_side(side)
	
	# Fill the collision information
	info.fill_physics_side(side, to_global(com), lcRef.velocity, rcRef.angularVelocity,
		invMass, invInertia, restitution, friction)
	
	return true

#endregion

#region Private
func _on_hurtbox_collision_impact_received_pcr2d(collisionResult: PhysicsCollisionResult2D) -> void:
	apply_collision_response(collisionResult, PhysicsCollisionInfo2D.Side.TARGET)

#endregion
#endregion
