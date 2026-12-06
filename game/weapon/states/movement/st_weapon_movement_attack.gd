extends StWeaponMovementBase
class_name StWeaponMovementAttack

const STATE_ID: StringName = &"st_weapon_movement_attack"

#region Signals

#endregion

#region Exports
## Attack spring damping ratio (relative to inferred critical)
@export var drLin: float = 0.92
## Max target point reach.
## Limits the distance from the wielder to the handle target position
@export var targetReach: float = 30.
## Half-life used to smooth the measured target point velocity
@export var targetVelTHF: float = 0.01
## Max weapon reach.
## Limits the distance from the wielder to the weapon handle
@export var wReach: float = 35.

## Wielder linear velocity inheritance ratio
@export var wielderLinInh: float = 0.8
## Wielder tangential velocity inheritance ratio
@export var wielderTanInh: float = 0.2

## Max weapon velocity
@export var maxVelocityMagn: float = 5000.

## Max linear force
@export var maxForce: float = 500000.
## Max torque
@export var maxTorque: float = 500000.

## Rotation damping ratio relative to inferred critical
@export var drAng: float = 0.92
## Wielder angular velocity inheritance ratio
@export var wielderAngInh: float = 0.2

## A curve that defines a fraction of max strength applied to the handle
## depending on the distance between the handle and the target point,
## has a shape that provides bonus force at a sweetspot
@export var distanceForceCurveBonus: Curve = null 
## The second curve that has a shape similar to the previous one
## but does not provide bonus force at sweetspot
@export var distanceForceCurveBase: Curve = null 
## The max force that can be applied to the weapon handle
@export var forceScale: float = 3200.

## A curve that defines a fraction of max torque applied to the weapon
## depending on the shortest angular distance to the target rotation,
## has a shape that provides bonus torque at a sweetspot
@export var distanceTorqueCurveBonus: Curve = null
## The second curve that has a shape similar to the previous one
## but does not provide bonus torque at sweetspot
@export var distanceTorqueCurveBase: Curve = null
## The max target rotation torque that can be applied to the weapon
@export var torqueScale: float = 8000.

#endregion

#region State
## Damping coefficient
var damp: float = 0.
## Angular damping coefficient
var angDamp: float = 0.

## Attack spring-based velocity component
var attackVel: Vector2 = Vector2.ZERO

## Inputted target
var inputtedTarget: Vector2 = Vector2.ZERO
## Target point velocity relative to the wielder
var targetVel: Vector2 = Vector2.ZERO

## Final linear distance force score
var score: float = 1.

## Target point position from the previous physics update relative to the wielder
var previousTargetPosition: Vector2 = Vector2.ZERO
## Characteristic speed of the weapon computed via spring frequency
var characteristicSpeed: float = 0.
#endregion

#region Methods
#region System
func _ready() -> void:
	super._ready()

	assert(targetReach >= 0., "Attack target reach must be non-negative")
	assert(wReach >= 0., "Weapon reach must be non-negative")
	assert(forceScale >= 0., "Attack force scale must be non-negative")
	assert(torqueScale >= 0., "Attack torque scale must be non-negative")
	assert(maxForce >= 0., "Maximum attack force must be non-negative")
	assert(maxTorque >= 0., "Maximum attack torque must be non-negative")
	assert(distanceForceCurveBonus != null,
		"Attack bonus distance force curve must be non null"
	)
	assert(distanceForceCurveBase != null,
		"Attack base distance force curve must be non null"
	)
	assert(distanceTorqueCurveBonus != null,
		"Attack bonus distance torque curve must be non null"
	)
	assert(distanceTorqueCurveBase != null,
		"Attack base distance torque curve must be non null"
	)

	# Compute the linear movement "spring stiffness" using the max force and max distance
	var maxTargetDistance: float = maxf(targetReach + wReach, 1e-5)
	var kLin: float = maxf(forceScale, 0.) / maxTargetDistance
	damp = drLin * 2. * sqrt(max(object.weapon.movementMass, 1e-5) * max(kLin, 0.))

	# Compute angular damping using stiffness inferred from max torque and angular distance
	var kAng: float = maxf(torqueScale, 0.) / PI
	angDamp = drAng * 2. * sqrt(
		max(kAng, 0.) * max(object.weapon.movementInertia, 1e-5)
	)
	
	characteristicSpeed = (
		maxTargetDistance
		* sqrt(maxf(kLin, 0.) / maxf(object.weapon.movementMass, 1e-5))
	)

	assert(object.get_property_list().any(func(p): return p.name == "returned"), 
		("Object controlled by StWeaponMovementBase must have [bool returned] field.")
	)

func physics_update(delta: float) -> void:
	# ======================================
	# Target point
	# ======================================

	# Compute target point position
	var localTargetPosition: Vector2 = object.unitTarget * targetReach
	# Compute the raw target velocity using finite differences
	var rawTargetVel: Vector2 = (localTargetPosition - previousTargetPosition) / maxf(delta, 1e-5)
	
	# Compute smoothed target velocity
	var targetVelLambda: float = log(2.) / maxf(targetVelTHF, 1e-5)
	var targetVelAlpha: float = 1. - exp(-targetVelLambda * delta)
	targetVel = targetVel.lerp(rawTargetVel, targetVelAlpha)
	
	# Save previous target position
	previousTargetPosition = localTargetPosition

	var entGPos: Vector2 = get_target_center()
	# Compute the inputted target
	inputtedTarget = entGPos + localTargetPosition

	# ======================================
	# Handle
	# ======================================

	# Get current handle state
	# Compute the displacement from the handle to the target
	var handleOffset: Vector2 = object.get_handle_offset()
	# Handle position
	var handlePosition: Vector2 = object.wPosition + handleOffset
	var relHandleVel: Vector2 = attackVel + object.springAngularVelocity * Vector2(-handleOffset.y, handleOffset.x)

	# ======================================
	# Compute weapon control quality score
	# ======================================

	# Compute force by sampling a force curve based on the distance to the target
	# Get target point offset from the handle
	var targetOffset: Vector2 = inputtedTarget - handlePosition
	var targetDistance: float = targetOffset.length()
	# Max possible distance from the handle to the target
	var maxTargetDistance: float = targetReach + wReach
	
	# Get normalized distance from handle to target
	var normalizedDistance: float = clampf(
		targetDistance / maxf(maxTargetDistance, 1e-5),
		0.,
		1.
	)
	
	
	# Reset the final control score before evaluating moving-handle control
	var controlScore: float = 1.

	# Compute relative velocity
	var targetRelHandle: Vector2 = targetVel - relHandleVel

	var relHandleVelMagn: float = relHandleVel.length()
	# If handle is moving
	if relHandleVelMagn > 1e-2:
		var relHandleVelDir: Vector2 = relHandleVel / relHandleVelMagn
		# Project the relative velocity on the handle velocity directon
		var relVelProj: float = abs(targetRelHandle.dot(relHandleVelDir))
		var velocityScore: float = clampf(
			1. - relVelProj / maxf(characteristicSpeed, 1e-5),
			0.,
			1.
		)
		# Punish the case of static target with moving handle even harder
		var anyInputScore: float = smoothstep(0., 0.1 * relHandleVelMagn, targetVel.length())
		controlScore = smoothstep(0., 1., velocityScore * anyInputScore)
	
	var bonusDistanceScore: float = (
		distanceForceCurveBonus.sample_baked(normalizedDistance)
		if distanceForceCurveBonus
		else 0.
	)
	var baseDistanceScore: float = (
		distanceForceCurveBase.sample_baked(normalizedDistance)
		if distanceForceCurveBase
		else 0.
	)

	# CONSIDERATION: Smooth the final control score similarly to targetVel, with slower gain and faster loss
	# Interpolate between the base and the bonus distance scores based on the control score
	score = controlScore * bonusDistanceScore + (1. - controlScore) * baseDistanceScore

	# ======================================
	# Handle linear movement
	# ======================================

	var sF := Vector2.ZERO

	# Compute the force
	if targetDistance > 1e-5:
		sF = (
			targetOffset / targetDistance
			* maxf(forceScale, 0.)
			* score
		)


	# Compute damping from the attack velocity
	var dF: Vector2 = -damp * relHandleVel

	# Compute the final force
	var fF: Vector2 = sF + dF
	fF = fF.limit_length(maxf(maxForce, 0.))

	# Compute the linear acceleration
	var acc: Vector2 = fF / max(object.weapon.movementMass, 1e-5)

	# Apply the acceleration to the attack velocity
	attackVel += delta * acc

	# Compute the additional velocity component from the wielder movement
	var angularVelocity3: Vector3 = Vector3(0., 0., object.weapon.rcRef.angularVelocity)
	var r: Vector2 = handlePosition - entGPos
	var r3: Vector3 = Vector3(r.x, r.y, 0.)
	
	var tangVel3: Vector3 = angularVelocity3.cross(r3)
	var tangVel: Vector2 = Vector2(tangVel3.x, tangVel3.y)

	var wielderMomentum: Vector2 = wielderLinInh * object.weapon.lcRef.velocity + wielderTanInh * tangVel

	# Compute the velocity as the sum of sping and inherited velocity
	object.wVelocity = wielderMomentum + attackVel
	object.wVelocity = object.wVelocity.limit_length(maxVelocityMagn)

	# Update the position
	# In the attack state the full velocity of the weapon is used
	object.wPosition += delta * object.wVelocity

	# Limit the handle reach
	var nextHandlePosition: Vector2 = object.wPosition + handleOffset
	var limitedHandlePosition: Vector2 = _limit_to_reach(
		nextHandlePosition,
		entGPos,
		wReach
	)

	if not nextHandlePosition.is_equal_approx(limitedHandlePosition):
		var reachNormal: Vector2 = (nextHandlePosition - entGPos).normalized()
		var outwardSpeed: float = maxf(object.wVelocity.dot(reachNormal), 0.)

		if outwardSpeed > 0.:
			object.wVelocity -= reachNormal * outwardSpeed
			attackVel = object.wVelocity - wielderMomentum

	object.wPosition = limitedHandlePosition - handleOffset

	# ======================================
	# Handle rotation
	# ======================================

	# Compute the torque from linear force
	var fTorque: float = VectorMath.cross_2d(handleOffset, fF)

	# Compute shortest signed angular distance to the target rotation
	var targetAngleOffset: float = wrapf(
		object.targetRotation - object.rotation,
		-PI,
		PI
	)
	var normalizedAngleDistance: float = clampf(
		absf(targetAngleOffset) / PI,
		0.,
		1.
	)

	var bonusDistanceTorqueScore: float = (
		distanceTorqueCurveBonus.sample_baked(normalizedAngleDistance)
		if distanceTorqueCurveBonus
		else 0.
	)
	var baseDistanceTorqueScore: float = (
		distanceTorqueCurveBase.sample_baked(normalizedAngleDistance)
		if distanceTorqueCurveBase
		else 0.
	)
	var distanceTorqueScore: float = (
		controlScore * bonusDistanceTorqueScore
		+ (1. - controlScore) * baseDistanceTorqueScore
	)

	# Compute target rotation torque and angular damping torque
	var targetTorque: float = (
		signf(targetAngleOffset)
		* maxf(torqueScale, 0.)
		* distanceTorqueScore
	)
	var dampingTorque: float = -angDamp * object.springAngularVelocity
	
	# Compute final torque
	var torqueLimit: float = maxf(maxTorque, 0.)
	var torque: float = clampf(
		fTorque + targetTorque + dampingTorque,
		-torqueLimit,
		torqueLimit
	)
	
	# Get safe inertia
	var sInertia: float = max(object.inertia, 1e-5)

	# Compute angular acceleration
	var aAcc: float = torque / sInertia

	# Integrate into the spring angular velocity component
	object.springAngularVelocity += aAcc * delta

	# Additionally inherit the wielder angular velocity
	object.angularVelocity = object.springAngularVelocity + wielderAngInh * object.weapon.rcRef.angularVelocity
	
	# Update the rotation
	object.rotation += object.angularVelocity * delta

	# print("+++++++++++")
	# print(targetVel.length())
	# print(attackVel.length())
	# print("+++++++++++")

func enter(previousStateId: StringName, data: Dictionary = {}) -> void:
	super.enter(previousStateId, data)
	object.returned = false
	attackVel = Vector2.ZERO
	targetVel = Vector2.ZERO
	score = 1.
	previousTargetPosition = object.unitTarget * targetReach
	object.springAngularVelocity = 0.
#endregion

#region Interface
func get_state_id() -> StringName:
	return STATE_ID

## Returns the world-space center of the attack target circle.
func get_target_center() -> Vector2:
	return object.weapon.lcRef.entity.global_position

## Returns the unit input mapped into the attack target circle in world space.
func get_target_position() -> Vector2:
	return get_target_center() + object.unitTarget * targetReach

## Returns the radius of the attack target circle.
func get_target_reach() -> float:
	return targetReach

## Returns whether this is the weapon's currently active movement state.
func is_active_state() -> bool:
	return object != null and object.fsmM != null and object.fsmM.state == self

#endregion

#region Private

#endregion
#endregion
