extends State
## Base class for states that control
## entity movement. Has an export variable
## [object] for a node that MUST have the [Vector2
## velocity] and [Vector2 direction] fields
## that are being changed by this state.
class_name StEntityLocomotionBase

#region Signals

#endregion

#region Exports
## Controlled object. MUST have [Vector2 velocity] and
## [Vector2 direction] fields.
@export var object: Node
#endregion

#region State

#endregion

#region Methods
#region System
func _ready() -> void:
	assert(object != null, 
		("Object controlled by StEntityLocomotionBase must be non null.")
	)
	assert(object.get_property_list().any(func(p): return p.name == "velocity"), 
		("Object controlled by StEntityLocomotionBase must have [Vector2D velocity] field.")
	)
	assert(object.get_property_list().any(func(p): return p.name == "direction"), 
		("Object controlled by StEntityLocomotionBase must have [Vector2D direction] field.")
	)
#endregion

#region Interface

#endregion

#region Private
func _decelerate(velocity: Vector2, friction: float, delta: float) -> Vector2:
	# Define result velocity
	var vRes: Vector2 = Vector2.ZERO

	# Magnitude
	var vM: float = velocity.length()
	# Magnitude change
	var dVM: float = delta * friction

	# If stationary or close to stationary return ZERO
	if vM <= dVM or vM <= 1e-5:
		return Vector2.ZERO
	
	# Else decelerate due to friction
	vRes = velocity - dVM * (velocity / vM)
	return vRes

func _accelerate(velocity: Vector2, acceleration: float, friction: float, direction: Vector2, targetMagnitude: float, delta: float) -> Vector2:
	# Define result velocity
	var vRes: Vector2 = Vector2.ZERO

	# Magnitude
	var vM: float = velocity.length()

	# Compute the magnitude limiting value
	var limVal: float = max(vM - friction * delta, targetMagnitude)

	if direction.length_squared() > 1e-10 and acceleration > 1e-5:
		# If stationary or close to stationary just accelerate in the given direction
		if vM <= 1e-5:
			vRes = velocity + delta * acceleration * direction
		# Else do the computations
		else:
			# Decompose velocity into 2 perpendicular components:
			# 1. Projection onto acceleration direction
			# 2. Remaining component

			vRes = velocity

			# Velocity direction
			var velDir: Vector2 = velocity / vM

			# Decompose velocity
			var velProj: Vector2 = velocity.project(direction)
			var velProjM: float = velProj.length()
			var velPerp: Vector2 = velocity - velProj
			var velPerpM: float = velPerp.length()

			var vDirDotDirection: float = velDir.dot(direction)


			assert(velocity.project(Vector2(0., 1.)) == velocity.project(Vector2(0., -1.)))

			# Decelerate the projected component with friction
			# if acceleration is in the opposing direction

			if vDirDotDirection < 0. and velProjM > 1e-5:
				var velProjDir: Vector2 = velProj / velProjM
				var velProjFrictionDelta: Vector2 = delta * friction * vDirDotDirection * velProjDir

				if velProjFrictionDelta.length() > velProjM:
					velProj = Vector2.ZERO
				else: 
					velProj += velProjFrictionDelta


			# Also apply FRICTION to the perpendicular component
			if velPerpM > 1e-5:
				var velPerpDir: Vector2 = velPerp / velPerpM
				var velPerpFrictionDelta: Vector2 = -delta * friction * (1. - absf(vDirDotDirection)) * velPerpDir

				if velPerpFrictionDelta.length() > velPerpM:
					velPerp = Vector2.ZERO
				else:
					velPerp += velPerpFrictionDelta
			
			# Apply acceleration
			vRes = velProj + velPerp
			vRes += delta * acceleration * direction
			
	
	# Limit velocity length
	vRes = vRes.limit_length(limVal)

	return vRes
		
#endregion
#endregion
