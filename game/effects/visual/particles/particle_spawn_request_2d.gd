extends RefCounted
## Describes one transient particle effect spawn
class_name ParticleSpawnRequest2D

#region Signals

#endregion

#region Exports

#endregion

#region State
## Particle scene
var particleScene: PackedScene = null

## Global transform of the particle effect
var globalTransform: Transform2D = Transform2D.IDENTITY

## Particle effect intensity
var intensity: float = .5:
	set(value):
		intensity = clampf(value, 0., 1.)
#endregion

#region Methods
#region System

#endregion

#region Interface

#endregion

#region Private

#endregion
#endregion
