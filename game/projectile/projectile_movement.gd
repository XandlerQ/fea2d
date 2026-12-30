@abstract
extends Resource
## Defines shared movement settings and keeps per-shot values in ProjectileState
class_name ProjectileMovement

#region Signals

#endregion

#region Exports

#endregion

#region State

#endregion

#region Methods
#region System

#endregion
#region Interface
## Initializes position and velocity and any private shot data
@abstract func initialize(state: ProjectileState) -> void

## Updates movement after elapsed time advances
@abstract func step(state: ProjectileState, delta: float) -> void
#endregion
#region Private

#endregion
#endregion
