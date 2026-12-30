@tool
extends Node
## Advances shared flight state and applies it to the projectile
class_name CProjectileMovementRotation

#region Signals

#endregion

#region Exports
## Projectile whose transform follows the flight
@export var projectile: Projectile = null
## Computes position and velocity
@export var movement: ProjectileMovement = null
## Computes angle and angular velocity after movement
@export var rotation: ProjectileRotation = null
#endregion

#region State
#endregion

#region Methods
#region System
func _ready() -> void:
	set_physics_process(false)
	if Engine.is_editor_hint():
		return

	assert(projectile != null,
		("CProjectileMovementRotation requires a projectile.")
	)
	assert(movement != null,
		("CProjectileMovementRotation requires a movement resource.")
	)
	assert(rotation != null,
		("CProjectileMovementRotation requires a rotation resource.")
	)

func _physics_process(delta: float) -> void:
	projectile.state.elapsedTime += delta

	movement.step(projectile.state, delta)
	rotation.step(projectile.state, delta)
	_control_projectile()

func _get_configuration_warnings() -> PackedStringArray:
	# Missing flight assignments
	var warnings: PackedStringArray = []
	if not projectile:
		warnings.append("A projectile is required.")
	if not movement:
		warnings.append("A movement resource is required.")
	if not rotation:
		warnings.append("A rotation resource is required.")
	return warnings
#endregion
#region Interface
## Applies the initial global pose while flight processing is disabled
func initialize() -> void:
	projectile.state.position = projectile.state.origin
	projectile.state.angle = projectile.state.launchDirection.angle()

	movement.initialize(projectile.state)
	rotation.initialize(projectile.state)
	_control_projectile()
#endregion

#region Private
func _control_projectile() -> void:
	projectile.global_position = projectile.state.position
	projectile.global_rotation = projectile.state.angle
	if projectile.state.finished:
		projectile.queue_free()
#endregion
#endregion
