extends Node2D
## Controls a one-shot particle emitter
class_name TransientParticles2D

#region Signals
signal finished()
#endregion

#region Exports
## Particle emitter controlled
@export var particles: GPUParticles2D = null

## Whether to free the effect
@export var freeOnFinished: bool = true

## Normalized effect intensity
## An 0.5 preserves particle material values
@export_range(0., 1., 0.01) var intensity: float = 0.5:
	set(value):
		intensity = clampf(value, 0., 1.)
		_apply_intensity()

## Velocity multiplier at intensity 0.
@export var lowIntensityVelocityMultiplier: float = 1.
## Velocity multiplier at intensity 1.
@export var highIntensityVelocityMultiplier: float = 15.

## Spread multiplier at intensity 0.
@export var lowIntensitySpreadMultiplier: float = 1.
## Spread multiplier at intensity 1.
@export var highIntensitySpreadMultiplier: float = 0.25
#endregion

#region State
var _processMaterial: ParticleProcessMaterial = null

var _baseVelocityMin: float = 0.
var _baseVelocityMax: float = 0.
var _baseSpread: float = 0.
#endregion

#region Methods
#region System
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	assert(
		particles != null,
		("TransientParticles2D requires a GPUParticles2D child or reference.")
	)
	assert(
		particles.one_shot,
		("TransientParticles2D requires its particle emitter to be one-shot.")
	)
	assert(
		particles.process_material is ParticleProcessMaterial,
		("TransientParticles2D requires a ParticleProcessMaterial.")
	)

	if not particles.finished.is_connected(_on_particle_emitter_finished):
		particles.finished.connect(_on_particle_emitter_finished)

	_prepare_process_material()

#endregion

#region Interface
## Applies spawn request configuration configuration
func apply_spawn_request(request: ParticleSpawnRequest2D) -> void:
	if not request:
		return

	intensity = request.intensity

func start() -> void:
	if not is_instance_valid(particles):
		return

	_apply_intensity()
	particles.restart()
	particles.emitting = true

func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	var configuredEmitter: GPUParticles2D = particles

	if not configuredEmitter:
		warnings.append("A GPUParticles2D emitter is required.")
	elif not configuredEmitter.one_shot:
		warnings.append("The particle emitter must be configured as one-shot.")
	elif not (configuredEmitter.process_material is ParticleProcessMaterial):
		warnings.append("The particle emitter requires a ParticleProcessMaterial.")

	return warnings

#endregion

#region Private
func _prepare_process_material() -> void:
	var sourceMaterial: ParticleProcessMaterial = particles.process_material as ParticleProcessMaterial
	if not sourceMaterial:
		return

	_processMaterial = sourceMaterial.duplicate() as ParticleProcessMaterial
	particles.process_material = _processMaterial

	_baseVelocityMin = _processMaterial.initial_velocity_min
	_baseVelocityMax = _processMaterial.initial_velocity_max

	_baseSpread = _processMaterial.spread

	_apply_intensity()

func _apply_intensity() -> void:
	if not _processMaterial:
		return

	var velocityMultiplier: float = lerpf(
		lowIntensityVelocityMultiplier,
		highIntensityVelocityMultiplier,
		intensity
	)
	var spreadMultiplier: float = lerpf(
		lowIntensitySpreadMultiplier,
		highIntensitySpreadMultiplier,
		intensity
	)

	_processMaterial.initial_velocity_min = _baseVelocityMin * velocityMultiplier
	_processMaterial.initial_velocity_max = _baseVelocityMax * velocityMultiplier

	_processMaterial.spread = clampf(_baseSpread * spreadMultiplier, 0., 180.)

func _on_particle_emitter_finished() -> void:
	finished.emit()

	if freeOnFinished:
		queue_free()

#endregion
#endregion
