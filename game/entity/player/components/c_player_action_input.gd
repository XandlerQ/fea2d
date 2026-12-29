@tool
extends Node
## Defines an interface to get inputs
## for player actions.
class_name CPlayerActionInput

#region Signals

#endregion

#region Exports
## Player reference
@export var player: Player = null

## Center of the control circle as a ratio of the viewport size
@export var targetCircleCenterRatio: Vector2 = Vector2(0.5, 0.5)
## Radius of the control circle as a ratio of the viewport's shorter side
@export_range(0.01, 1.) var targetCircleRadiusRatio: float = 0.35
#endregion

#region State
## Cached target position within the unit control circle
var unitTargettedPoint: Vector2 = Vector2.ZERO
var usingControllerAim: bool = false
#endregion

#region Methods
#region System
func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return

	if event is InputEventMouseMotion and not event.relative.is_zero_approx():
		usingControllerAim = false
	elif event is InputEventJoypadMotion:
		if event.is_action("AimLeft") or event.is_action("AimRight") \
				or event.is_action("AimForward") or event.is_action("AimBackward"):
			if not _get_controller_aim().is_zero_approx():
				usingControllerAim = true

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if usingControllerAim:
		unitTargettedPoint = _get_controller_aim()
		return

	unitTargettedPoint = _get_mouse_aim()
#endregion

#region Interface
func get_attack_pressed() -> bool:
	if usingControllerAim:
		return not _get_controller_aim().is_zero_approx()
	return Input.is_action_pressed("Attack")

## Returns the active target within the unit control circle
func get_unit_targetted_point() -> Vector2:
	return unitTargettedPoint

## Returns the center of the fixed mouse control circle in viewport space
func get_target_circle_center() -> Vector2:
	return get_viewport().get_visible_rect().size * targetCircleCenterRatio

## Returns the radius of the fixed mouse control circle in viewport space
func get_target_circle_radius() -> float:
	var viewportSize: Vector2 = get_viewport().get_visible_rect().size
	return minf(viewportSize.x, viewportSize.y) * targetCircleRadiusRatio

## Returns the active target in world space
func get_global_targetted_point() -> Vector2:
	if usingControllerAim:
		var target := get_target_circle_center() + _get_controller_aim() * get_target_circle_radius()
		return player.get_canvas_transform().affine_inverse() * target
	return player.get_global_mouse_position()

func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if not player:
		warnings.append("A Player reference is required.")
	return warnings

#endregion

#region Private
func _get_controller_aim() -> Vector2:
	return Input.get_vector("AimLeft", "AimRight", "AimForward", "AimBackward")

func _get_mouse_aim() -> Vector2:
	var circleCenter: Vector2 = get_target_circle_center()
	var circleRadius: float = get_target_circle_radius()
	var mousePosition: Vector2 = get_viewport().get_mouse_position()

	return ((mousePosition - circleCenter) / maxf(circleRadius, 1e-5)).limit_length(1.)
#endregion
#endregion
