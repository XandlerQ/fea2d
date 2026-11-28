@tool
extends Control
class_name WeaponControlVisualizer

#region Signals

#endregion

#region Exports
@export var player: Player = null

## Scene-owned sprite used to display the control circle
@onready var controlCircle: Sprite2D = get_node_or_null("%ControlCircle") as Sprite2D
## Scene-owned sprite used to display the control point
@onready var controlPoint: Sprite2D = get_node_or_null("%ControlPoint") as Sprite2D

## Enables the visualization
@export var displayEnabled: bool = true
## Only displays the visualization while attack input is held
@export var showOnlyWhileAttacking: bool = false
#endregion

#region State
## Input component whose normalized target and control-circle geometry are shown
var cpai: CPlayerActionInput = null
#endregion

#region Methods
#region System
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	assert(player != null,
		("Player player of WeaponControlVisualizer must be non null")
	)
	assert(controlCircle != null,
		("Control circle sprite of WeaponControlVisualizer must be non null")
	)
	assert(controlPoint != null,
		("Control point sprite of WeaponControlVisualizer must be non null")
	)

	cpai = player.cpai

	assert(cpai != null,
		("CPlayerActionInput cpai of WeaponControlVisualizer must be non null")
	)

	controlPoint.scale = Vector2(4., 4.)

	_update_visualization()

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var shouldDisplay: bool = displayEnabled

	if showOnlyWhileAttacking and cpai:
		shouldDisplay = shouldDisplay and cpai.get_attack_pressed()

	if visible != shouldDisplay:
		visible = shouldDisplay

	if shouldDisplay:
		_update_visualization()
#endregion

#region Interface
func set_display_enabled(enabled: bool) -> void:
	displayEnabled = enabled

func toggle_display() -> void:
	displayEnabled = not displayEnabled

func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if not player:
		warnings.append("A player reference is required")
	if not (get_node_or_null("%ControlCircle") is Sprite2D):
		warnings.append("A unique ControlCircle Sprite2D child is required")
	if not (get_node_or_null("%ControlPoint") is Sprite2D):
		warnings.append("A unique ControlPoint Sprite2D child is required")
	return warnings
#endregion

#region Private
func _update_visualization() -> void:
	var circleCenter: Vector2 = cpai.get_target_circle_center()
	var circleRadius: float = cpai.get_target_circle_radius()

	controlCircle.position = circleCenter
	controlPoint.position = (
		circleCenter
		+ cpai.get_unit_targetted_point() * circleRadius
	)

	_update_circle_scale(circleRadius)

func _update_circle_scale(circleRadius: float) -> void:
	if not controlCircle or not controlCircle.texture:
		return

	var textureSize: Vector2 = controlCircle.texture.get_size()
	var textureRadius: float = 0.5 * minf(textureSize.x, textureSize.y)
	if textureRadius < 1e-5:
		return

	controlCircle.scale = Vector2.ONE * circleRadius / textureRadius

#endregion
#endregion
