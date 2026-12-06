extends Node
## Particle component that handles transient particle spawn request creation
class_name ImpactParticleComponent2D

#region Signals

#endregion

#region Exports
## Hurtbox to listen to
@export var hurtbox: Hurtbox2D = null

## Transient particle scene
@export var particleScene: PackedScene = null
#endregion

#region State

#endregion

#region Methods
#region System
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	assert(
		hurtbox != null,
		("ImpactParticleComponent2D requires a Hurtbox2D reference.")
	)
	assert(
		particleScene != null,
		("ImpactParticleComponent2D requires a particle scene.")
	)

	if not hurtbox.impact_received.is_connected(_on_hurtbox_impact_received):
		hurtbox.impact_received.connect(_on_hurtbox_impact_received)

#endregion

#region Interface
func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []

	if not hurtbox:
		warnings.append("A Hurtbox2D reference is required.")
	if not particleScene:
		warnings.append("A transient particle scene is required.")

	return warnings

#endregion

#region Private
func _on_hurtbox_impact_received(impactContext: ImpactContext2D) -> void:
	if not impactContext:
		return

	var particleManager: TransientParticleManager2D = TransientParticleManager2D.get_instance()
	if not particleManager:
		return
	
	# Compute particle intensity
	# CONSIDERATION: create a better system to determine collision intensity
	var relVel: Vector2 = impactContext.cpVelS - impactContext.cpVelT
	var intensity: float = clampf(relVel.length() / 450., 0., 1.)

	print(intensity)

	# Compute the resulting direction: depending on the intensity either along the relative speed
	# or normal
	var relVelMagn: float = relVel.length()
	var particleDir: Vector2 = impactContext.normal

	if relVelMagn > 1e-5:
		var relVelDir: Vector2 = relVel / relVelMagn

		particleDir = intensity * relVelDir + (1. - intensity) * impactContext.normal


	var particleTransform: Transform2D = Transform2D(
		particleDir.angle(),
		impactContext.globalPosition
	)

	var request: ParticleSpawnRequest2D = ParticleSpawnRequest2D.new()

	request.particleScene = particleScene
	request.globalTransform = particleTransform
	request.intensity = intensity

	particleManager.spawn_particles(request)

#endregion
#endregion
