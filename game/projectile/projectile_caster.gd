@tool
extends Node
## Creates a projectile in the level container and captures its launch conditions
class_name CProjectileCaster

#region Signals

#endregion

#region Exports
## Entity responsible for each shot
@export var attacker: Entity = null
## Scene with a Projectile root
@export var projectilePackedScene: PackedScene = null
## Marker supplying the global launch position
@export var projectileSpawnPoint: Marker2D = null
## Optional explicit container overriding group lookup
@export var projectileContainer: ProjectileContainer = null
#endregion

#region State
## Distance to the fallback destination for direction-only shots
const DEFAULT_TARGET_DISTANCE: float = 100.
#endregion

#region Methods
#region System
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	assert(attacker != null,
		("CProjectileCaster requires an attacking entity.")
	)
	assert(projectilePackedScene != null,
		("CProjectileCaster requires a projectile scene.")
	)
	assert(projectileSpawnPoint != null,
		("CProjectileCaster requires a spawn point.")
	)

func _get_configuration_warnings() -> PackedStringArray:
	# Missing caster assignments
	var warnings: PackedStringArray = []
	if not attacker:
		warnings.append("An attacking entity is required.")
	if not projectilePackedScene:
		warnings.append("A projectile scene is required.")
	if not projectileSpawnPoint:
		warnings.append("A spawn point is required.")
	return warnings
#endregion
#region Interface
## Fires in a world-space direction independent of marker rotation
func cast_projectile(aimDirection: Vector2) -> void:
	# Capture the spawn position once for both aim fields
	var state: ProjectileState = _generate_state()
	state.launchDirection = aimDirection.normalized()
	state.targetPosition = state.origin + state.launchDirection * DEFAULT_TARGET_DISTANCE
	_launch(state)

## Fires toward a fixed global point
func cast_projectile_at(targetPosition: Vector2) -> void:
	# Preserve the destination for movement behaviors that use distance
	var state: ProjectileState = _generate_state()
	state.targetPosition = targetPosition
	state.launchDirection = state.origin.direction_to(targetPosition)
	_launch(state)
#endregion
#region Private
func _generate_state() -> ProjectileState:
	# Snapshot the attacker motion before adding the projectile to the tree
	var state: ProjectileState = ProjectileState.new()
	state.attacker = attacker
	state.attackerVelocity = attacker.lcRef.velocity
	state.origin = projectileSpawnPoint.global_position
	return state

func _launch(state: ProjectileState) -> void:
	if not is_instance_valid(projectileContainer):
		projectileContainer = get_tree().get_first_node_in_group("projectile_containers") as ProjectileContainer
	if not projectileContainer:
		push_error("CProjectileCaster requires a ProjectileContainer in the level.")
		return

	# Validate the scene root before transferring ownership to the container
	var instance: Node = projectilePackedScene.instantiate()
	if not instance is Projectile:
		push_error("CProjectileCaster requires a scene with a Projectile root.")
		if instance:
			instance.free()
		return

	projectileContainer.add_child(instance)
	instance.initialize(state)
	instance.launch()
#endregion
#endregion
