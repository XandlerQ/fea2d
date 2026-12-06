@tool
extends Node2D
class_name WeaponTargetVisualizer

#region Signals

#endregion

#region Exports
## Attack state whose target reach and resolved target are visualized
@export var attackState: StWeaponMovementAttack = null

## Sprite used to display the attack target reach circle
@onready var reachCircle: Sprite2D = get_node_or_null("%ReachCircle") as Sprite2D
## Sprite used to display the resolved attack target point
@onready var inputtedTargetPoint: Sprite2D = get_node_or_null("%InputtedTargetPoint") as Sprite2D

## Enables the visualization
@export var displayEnabled: bool = true
## Only displays the visualization while the referenced attack state is active
@export var showOnlyWhileAttacking: bool = true
## Input target color for the lowest weapon control score
@export var badControlColor: Color = Color(0.85, 0.04, 0.04, 1.)
## Input target color for the highest weapon control score
@export var goodControlColor: Color = Color(0.04, 0.85, 0.04, 1.)
#endregion

#region State

#endregion

#region Methods
#region System
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	assert(attackState != null,
		("Attack state of WeaponTargetVisualizer must be non null")
	)
	assert(reachCircle != null,
		("Target reach sprite of WeaponTargetVisualizer must be non null")
	)
	assert(inputtedTargetPoint != null,
		("Target point sprite of WeaponTargetVisualizer must be non null")
	)

	# Follow the player position without inheriting the player's rotation
	top_level = true
	_update_visualization()

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not attackState:
		return
	
	var shouldDisplay: bool = displayEnabled
	if showOnlyWhileAttacking and attackState:
		shouldDisplay = shouldDisplay and attackState.is_active_state()

	visible = shouldDisplay

	_update_visualization()

#endregion

#region Interface
func set_display_enabled(enabled: bool) -> void:
	displayEnabled = enabled

func toggle_display() -> void:
	displayEnabled = not displayEnabled

func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if not attackState:
		warnings.append("An attack movement state is required")
	if not reachCircle:
		warnings.append("A target reach sprite is required")
	if not inputtedTargetPoint:
		warnings.append("A target point sprite is required")
	return warnings
#endregion

#region Private
func _update_visualization() -> void:
	var targetCenter: Vector2 = attackState.get_target_center()
	global_position = targetCenter
	global_rotation = 0.

	reachCircle.position = Vector2.ZERO
	inputtedTargetPoint.position = attackState.inputtedTarget - targetCenter

	var controlColor: Color = badControlColor.lerp(
		goodControlColor,
		clampf(attackState.score, 0., 1.)
	)
	controlColor.a = inputtedTargetPoint.self_modulate.a
	inputtedTargetPoint.self_modulate = controlColor
	
	_update_reach_sprite_scale()

# CONSIDERATION: remove the need for the scale update every iteration by wiring it through the weapon somehow.
func _update_reach_sprite_scale() -> void:
	if not reachCircle or not reachCircle.texture:
		return

	var textureSize: Vector2 = reachCircle.texture.get_size()
	var textureRadius: float = 0.5 * minf(textureSize.x, textureSize.y)
	if textureRadius < 1e-5:
		return

	var reachScale: float = attackState.get_target_reach() / textureRadius
	reachCircle.scale = Vector2.ONE * reachScale
#endregion
#endregion
