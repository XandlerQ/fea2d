extends RefCounted
## Stores launch snapshots and mutable world-space flight data for one projectile
class_name ProjectileState

#region Fields
## Entity responsible for this shot, possibly freed during flight
var attacker: Entity = null
## Attacker linear velocity at release
var attackerVelocity: Vector2 = Vector2.ZERO
## Global spawn point
var origin: Vector2 = Vector2.ZERO
## Intended direction before velocity inheritance
var launchDirection: Vector2 = Vector2.ZERO
## Global destination supplied or derived by the caster
var targetPosition: Vector2 = Vector2.ZERO

## Seconds since launch
var elapsedTime: float = 0.
## Global position
var position: Vector2 = Vector2.ZERO
## World units per second
var velocity: Vector2 = Vector2.ZERO
## Global orientation in radians
var angle: float = 0.
## Radians per second
var angularVelocity: float = 0.
## Requests despawn after applying the current step
var finished: bool = false

## Movement parameters specific to this shot
var movementData: Dictionary = {}
## Rotation parameters specific to this shot
var rotationData: Dictionary = {}
#endregion