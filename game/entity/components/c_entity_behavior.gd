@tool
extends Node
## Runs behavior rules and forwards movement and facing intent to the entity
class_name CEntityBehavior

#region Signals

#endregion

#region Exports
## Locomotion component reference
@export var lcRef: CEntityLocomotion = null
## Rotation component reference
@export var rcRef: CEntityRotation = null

## Perception available to conditions that need sensory information
@export var perceptionRef: CEntityPerception = null

## Optional graph overriding the FSM's initial state and defining transition priority
@export var behavioralGraph: BehavioralGraph = null

## Behavior state machine
@onready var fsm: FSM = get_node_or_null("%BehaviorFSM") as FSM
#endregion

#region State
## Desired movement direction
var desiredDirection: Vector2 = Vector2.ZERO
## Desired rotation angle
var desiredRotation: float = 0.
## Desired look target point
var desiredLookTarget: Vector2 = Vector2.ZERO

## Desired locomotion state string id
var desiredLocomotionStateId: StringName = &""
## Desired rotation state string id
var desiredRotationStateId: StringName = &""
#endregion

#region Methods
#region System
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	assert(lcRef != null,
		("Locomotion component reference of CEntityBehavior must be non null.")
	)
	assert(rcRef != null,
		("Rotation component reference of CEntityBehavior must be non null.")
	)
	assert(fsm != null,
		("Finite State Machine of CEntityBehavior must be non null.")
	)

	# The child FSM has registered its states and waits for the scene owner to be ready
	fsm.manuallyDriven = true

	if behavioralGraph:
		if not fsm.has_state(behavioralGraph.initialStateId):
			push_error("CEntityBehavior requires a registered graph initial state: %s" % behavioralGraph.initialStateId)
			set_physics_process(false)
			return
		fsm.initialState = fsm.states[behavioralGraph.initialStateId]


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not fsm or not fsm.state:
		return

	if behavioralGraph and (fsm.state.is_interruptible() or fsm.state.completed):
		_evaluate_transitions()

	# Run physics update for the behavioral state
	fsm.physics_update(delta)
	
	## Pass the intent to the locomotion component
	lcRef.direction = desiredDirection
	if desiredLocomotionStateId != &"":
		lcRef.request_state_change(desiredLocomotionStateId)

	## Pass the intent to the rotation component
	rcRef.targetRotation = desiredRotation
	rcRef.globTarget = desiredLookTarget
	if desiredRotationStateId != &"":
		rcRef.request_state_change(desiredRotationStateId)

#endregion

#region Interface
## Requests a behavior change when the current state permits it
func request_state_change(newStateId: StringName, data: Dictionary = {}) -> bool:
	if not fsm or not fsm.state:
		return false

	if fsm.state.is_interruptible() or fsm.state.completed:
		fsm.change_state(fsm.state, newStateId, data)

	return fsm.get_state_id() == newStateId


## Reports missing component dependencies in the editor
func _get_configuration_warnings() -> PackedStringArray:
	# Configuration issues for this observer
	var warnings: PackedStringArray = []

	if not lcRef:
		warnings.append("A locomotion component is required.")
	if not rcRef:
		warnings.append("A rotation component is required.")
	if not (get_node_or_null("%BehaviorFSM") is FSM):
		warnings.append("A unique BehaviorFSM child is required.")

	return warnings
#endregion

#region Private
func _evaluate_transitions() -> void:
	# Only rules leaving the current state compete for priority
	var currentStateId: StringName = fsm.get_state_id()

	for transition: BehavioralTransition in behavioralGraph.transitions:
		if not transition or transition.fromStateId != currentStateId:
			continue
		if not transition.condition or not fsm.has_state(transition.toStateId):
			continue

		if transition.condition.evaluate(self):
			request_state_change(transition.toStateId)
			return
#endregion
#endregion
