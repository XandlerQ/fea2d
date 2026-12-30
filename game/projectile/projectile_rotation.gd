@abstract
extends Resource
## Defines shared rotation settings and keeps per-shot values in ProjectileState
class_name ProjectileRotation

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
## Initializes angle and angular velocity and any private shot data
@abstract func initialize(state: ProjectileState) -> void

## Updates rotation after elapsed time advances
@abstract func step(state: ProjectileState, delta: float) -> void
#endregion
#region Private

#endregion
#endregion
