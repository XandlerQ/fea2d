extends Node2D
## World level particle manager for particle effects (singleton)
class_name TransientParticleManager2D

#region Signals

#endregion

#region Exports

#endregion

#region State
static var _instance: TransientParticleManager2D = null
#endregion

#region Methods
#region System
func _enter_tree() -> void:
	if is_instance_valid(_instance) and _instance != self:
		push_error("Only one TransientParticleManager2D may exist in the scene tree.")
		return

	_instance = self

func _exit_tree() -> void:
	if _instance == self:
		_instance = null
#endregion

#region Interface
## Returns the reference to the particle manager singleton
static func get_instance() -> TransientParticleManager2D:
	if not is_instance_valid(_instance):
		push_error("No TransientParticleManager2D is registered in the scene tree.")
		return null

	return _instance

## Unified interface function to create, place and start particles
func spawn_particles(request: ParticleSpawnRequest2D) -> TransientParticles2D:
	if not request:
		push_error("TransientParticleManager2D cannot spawn a null particle request.")
		return null

	if not request.particleScene:
		push_error("TransientParticleManager2D cannot spawn a null particle scene.")
		return null

	var particleNode: Node = request.particleScene.instantiate()
	
	if not (particleNode is TransientParticles2D):
		push_error("Particle scene root must be a TransientParticles2D.")
		particleNode.free()
		return null

	var particles: TransientParticles2D = particleNode as TransientParticles2D

	particles.transform = global_transform.affine_inverse() * request.globalTransform
	add_child(particles)
	particles.reset_physics_interpolation()

	particles.apply_spawn_request(request)
	
	particles.start()

	return particles

#endregion

#region Private

#endregion
#endregion
