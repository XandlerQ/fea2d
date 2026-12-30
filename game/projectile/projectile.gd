@tool
extends Node2D
## Retains the shot state and limits the lifetime of a launched projectile
class_name Projectile

#region Signals

#endregion

#region Exports
## Flight component controlling this projectile
@export var movementRotation: CProjectileMovementRotation = null
## Detects hurtboxes during flight
@export var hitbox: Hitbox2D = null
## Maximum flight duration in seconds
@export var lifetime: float = 20.
#endregion

#region State
## State shared with the flight component
var state: ProjectileState = null
## One-shot timer started at launch
@onready var _lifetimeTimer: Timer = $LifetimeTimer
#endregion

#region Methods
#region System
func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return

	# Disable the area before it enters the physics world
	hide()
	if hitbox:
		hitbox.monitoring = false
		hitbox.set_detection_enabled(false)

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	assert(movementRotation != null,
		("Projectile requires a movement and rotation component.")
	)
	assert(movementRotation.projectile == self,
		("Projectile requires its flight component to reference this projectile.")
	)
	assert(hitbox != null,
		("Projectile requires a hitbox.")
	)
	assert(_lifetimeTimer != null,
		("Projectile requires a LifetimeTimer child.")
	)

	top_level = true
	_lifetimeTimer.stop()
	_lifetimeTimer.one_shot = true
	_lifetimeTimer.timeout.connect(queue_free)

func _get_configuration_warnings() -> PackedStringArray:
	# Missing scene dependencies
	var warnings: PackedStringArray = []
	if not movementRotation:
		warnings.append("A movement and rotation component is required.")
	elif movementRotation.projectile != self:
		warnings.append("The flight component must reference this projectile.")
	if not hitbox:
		warnings.append("A projectile hitbox is required.")
	if not get_node_or_null("LifetimeTimer") is Timer:
		warnings.append("A Timer child named LifetimeTimer is required.")
	return warnings
#endregion


#region Interface
## Sets the global pose after tree entry while the projectile is inactive
func initialize(launchState: ProjectileState) -> void:
	state = launchState
	movementRotation.initialize()

## Activates the prepared shot once its children are ready
func launch() -> void:
	if state == null or state.finished:
		return

	reset_physics_interpolation()
	
	movementRotation.set_physics_process(true)
	hitbox.set_detection_enabled(true)

	_lifetimeTimer.start(lifetime)
	
	show()
#endregion
#region Private

#endregion
#endregion
