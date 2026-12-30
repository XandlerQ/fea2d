@tool
extends Node
## Tracks other entities overlapping the observer's sight area
class_name CEntityPerception

#region Signals

#endregion

#region Exports
## Observer excluded from its own sight list
@export var entity: Entity = null
## Monitoring area that defines sight range
@export var sightArea: Area2D = null
#endregion

#region State
## Other entities currently inside the sight area
var entitiesInSight: Array[Entity] = []
#endregion

#region Methods
#region System
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	assert(entity != null,
		("Observing entity of CEntityPerception must be non null.")
	)
	assert(sightArea != null,
		("Sight area of CEntityPerception must be non null.")
	)

	sightArea.body_entered.connect(_on_sight_area_body_entered)
	sightArea.body_exited.connect(_on_sight_area_body_exited)

	for body in sightArea.get_overlapping_bodies():
		_on_sight_area_body_entered(body)

func _get_configuration_warnings() -> PackedStringArray:
	# Missing Inspector assignments
	var warnings: PackedStringArray = []

	if entity == null:
		warnings.append("Assign the observing entity.")
	if sightArea == null:
		warnings.append("Assign the sight Area2D.")

	return warnings
#endregion

#region Interface
## Returns all valid visible entities in arrival order
func entities_in_sight() -> Array[Entity]:
	# Snapshot that callers can modify without changing overlap tracking
	var visibleEntities: Array[Entity] = []

	for candidate: Entity in entitiesInSight:
		if is_instance_valid(candidate):
			visibleEntities.append(candidate)

	return visibleEntities
#endregion

#region Private
func _on_sight_area_body_entered(body: Node2D) -> void:
	if body is Entity and body != entity and not entitiesInSight.has(body):
		entitiesInSight.append(body)


func _on_sight_area_body_exited(body: Node2D) -> void:
	if body is Entity:
		entitiesInSight.erase(body)
#endregion
#endregion
