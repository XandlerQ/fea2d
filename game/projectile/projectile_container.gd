extends Node2D
## Groups active projectiles under one level node for caster discovery
class_name ProjectileContainer

#region Signals

#endregion

#region Exports

#endregion

#region State

#endregion

#region Methods
#region System
func _enter_tree() -> void:
	add_to_group("projectile_containers")
#endregion

#region Interface

#endregion

#region Private

#endregion
#endregion
