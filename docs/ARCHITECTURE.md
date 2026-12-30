# FeA2D Architecture Reference

This is a compact map of the project's current implementation. It describes
what the major systems do and how they communicate. For rules about extending
them, see [Coding Guidelines](CODING_GUIDELINES.md).

## Project purpose

FeA2D is currently a top-down physics-combat prototype. Its most developed
feature is a physically simulated melee weapon whose movement uses state-specific
spring and curve-driven control, while collision response and damage depend on
physical velocity.

The repository is not yet a complete RPG. Enemies, projectile casting,
inventory, progression, UI, saving, and authored levels are either incomplete
or absent.

## Top-level layout

```text
core/   Reusable state, motion, collision, math, and visual-effect systems
game/   FeA2D-specific entities, combat, weapons, objects, and world scenes
ext/    Runtime art plus original and intermediate art assets
util/   Godot script templates
docs/   Internal architecture and development documentation
```

`game/` may depend on `core/`. `core/` should not depend on concrete game
objects such as `Player` or `Weapon`.

## Runtime entry point

`game/world/level.tscn` is the main scene configured in `project.godot`.

The current level contains:

```text
Level
├── Repeated debug-grid background
├── Player
│   └── Camera2D
└── PhysicsObject2D
    └── Hurtbox2D
```

`level.gd` only handles the `End Simulation` input and quits the application.
The level is a mechanics sandbox rather than a gameplay level.

The breakable physics object also contains a `HealthComponent` and an
`ImpactParticleComponent2D`. A level-owned `TransientParticleManager2D` holds
the transient effects created by impact responses.

## Player scene

`game/entity/player/player.tscn` composes the current player:

```text
Player: CharacterBody2D
├── CollisionShape2D
├── Sprite2D
├── CPlayerActionInput
├── CPlayerLocomotionInput
├── CPlayerLocomotionController
├── CEntityLocomotion
│   └── LocomotionFSM
│       ├── Idle
│       ├── Walk
│       ├── Sprint
│       └── Dash
├── CPlayerRotationController
├── CEntityRotation
│   └── RotationFSM
│       ├── TargetTHF
│       └── LookatTHF
├── Hand
│   └── Weapon
└── CPlayerWeaponController
```

`Player` inherits `Entity`. Its own script currently adds no behavior; the
scene's components provide the implementation.

## Input and controller flow

Player input is isolated behind two small interfaces:

- `CPlayerLocomotionInput` reads WASD movement, sprint, and dash.
- `CPlayerActionInput` reads attack input and maps mouse or right-stick aim into
  the unit control circle. Mouse movement selects the mouse. Right-stick motion
  outside the deadzone selects the controller. Releasing the stick centers the
  target and keeps controller aim active. Controller aim holds attack while the
  stick is outside the deadzone. Mouse aim uses the `Attack` action.

Controllers convert that raw input into generic component commands:

```text
Input
  → Player controller
    → State request / target value
      → Generic entity or weapon component
        → Active state updates simulation values
          → Component applies values to the Godot node
```

This separation allows future AI controllers to drive the same locomotion,
rotation, and weapon components without emulating player input.

## Entity perception

The optional `CEntityPerception` component takes an observing `entity` and a
monitoring `sightArea` (`Area2D`). Its `entitiesInSight` array tracks other
`Entity` bodies overlapping the area, including players. The area's shape and
collision mask determine which bodies it detects. Walls do not block sight yet.
The `entities_in_sight()` method returns a snapshot of all valid visible entities
in arrival order, or an empty array when none are visible.

## Entity forces and impulses

`Entity` exposes the physical properties and fills collision data through
`fill_collision_physics_info()`. Its `_ready()` asserts that both movement
components have been registered. `Entity` sends forces, impulses and collision
results directly to each component. `CEntityLocomotion` handles linear motion
and positional corrections. `CEntityRotation` handles torque and angular motion.
Each component tracks the physics tick independently for its own buffer.

`Entity.apply_force(force, pos)` and `apply_impulse(impulse, pos)`
take a world-space offset from the entity origin. The offset defaults to zero.
The lever arm is measured from the transformed center of mass. Use
`apply_central_force(force)` and `apply_central_impulse(impulse)` to act through
the center of mass without adding torque or angular impulse.

Impulses change component velocities immediately. Active movement and rotation
states can overwrite these velocities on their next update. Forces and torques
accumulate locally during a physics tick. On the next tick, locomotion calls
`integrate_forces(delta)` and rotation calls `integrate_torque(delta)` after
their respective state updates. Each consumes its contribution once. Rotation
also adds the angle produced by the new angular velocity increment, since the
state has already computed the base angle. Reapply a sustained force each tick.

## Entity locomotion

`Entity._ready()` sets `MOTION_MODE_FLOATING` for top-down movement so
`move_and_slide()` treats all contacts as walls.

`CEntityLocomotion` owns an entity's simulated linear velocity and intended
movement direction. Its manually driven state machine updates the velocity,
then the component integrates forces, copies velocity to the `CharacterBody2D` and calls
`move_and_slide()`.

Implemented player locomotion states:

- `st_entity_locomotion_idle` decelerates using friction.
- `st_entity_locomotion_walk` and `st_entity_locomotion_sprint` scale their respective
  target speeds by intensity. Player intensity rises linearly from zero to full
  speed at movement input magnitude `0.9` and stays at full speed above it.
- `st_entity_locomotion_dash` applies a curve-shaped, temporarily non-interruptible velocity burst.

The component remembers the last non-zero movement direction for facing while
the player is stationary.

### Entity collision modes

For rigid and static bodies, the locomotion component uses its selected mode:

- `MoveAndSlide`: use only Godot's normal kinematic response.
- `Force`: push contacted rigid bodies using an applied force.
- `PhysicsTarget`: run the custom impulse solver for the target only.
- `FullPhysics`: apply the custom result to both participants.

Entity pairs use both participants' modes, regardless of which reports the contact.
If either selects `Force`, both receive equal and opposite forces at the
contact point, even when the other selects `MoveAndSlide`. The force magnitude
is the closing speed at the contact point, including both angular velocities,
times the geometric mean of the two `pushForceCoeff` values, capped by the
lower `maxPushForce`. Both entities integrate the push on the next physics tick.

Two `FullPhysics` entities receive an immediate two-sided impulse response and
positional correction as needed. All other combinations use Godot's kinematic
response only, including `PhysicsTarget` paired with `FullPhysics` or itself.
Locomotion components share a per-tick pair cache. The first contact producing
a nonzero force, impulse or positional correction resolves the pair for that tick.

## Entity rotation

`CEntityRotation` owns rotation, target rotation, angular velocity, and an
optional global look target.

The player uses two manually driven states:

- `st_rotation_target_thf` smoothly faces the last movement direction.
- `st_rotation_lookat_thf` smoothly faces the aim target while attacking.

THF means turn half-life: the configured duration is the time required to
halve the remaining angular error. This produces frame-rate-independent
exponential smoothing.

Additional generic rotation states exist under `core/motion`, including direct,
spring, and velocity-aligned rotation, but are not used by the current player.

## Entity behavior

`CEntityBehavior` in `game/entity/test_entity.tscn` sets its scene-owned
`BehaviorFSM` to manual mode and ticks it once per physics step. It forwards the
active behavior's movement direction, facing targets, and optional state
requests to `CEntityLocomotion` and `CEntityRotation`.

`BehavioralCondition` is an abstract Resource for read-only behavior tests.
Subclasses implement `evaluate(behavior: CEntityBehavior) -> bool` and can
use the optional `perceptionRef` for sensory information.

When assigned, `behavioralGraph.initialStateId` overrides the FSM's scene
selection before the first state enters. Without a graph the FSM uses its own
initial state. The sample `game/entity/components/behavior/behgraph.tres`
starts in Wander. Its two `BCEntityInSight` conditions switch to Look At Entities when
another entity is visible and back to Wander when sight is empty. Both rules
require `perceptionRef`. Register `StEntityBehaviorLookAtEntities` under `BehaviorFSM`
and assign its `object` to the behavior component to enable these transitions.

`StEntityBehaviorLookAtEntities` requests locomotion idle and faces the nearest visible
entity each physics tick. Equal distances favor the first entity in sight order.

Before ticking an interruptible or completed state, the component checks
`BehavioralTransition` entries in array order. It skips incomplete rules,
unregistered destinations and rules whose `fromStateId` differs from the active
state. The first passing condition requests its `toStateId` and ends the scan.

`StEntityBehaviorBase` validates its exported `object` reference and the five
locomotion and rotation intent fields at startup. `StEntityBehaviorIdle` sets
its intent on entry. It requests `st_entity_locomotion_idle` for braking and
`st_rotation_target_thf` with the entity's current facing.

`StEntityBehaviorWander` samples destinations in a square around an exported
global center. The radius is the square's half-width. It requests walking and
movement-facing rotation until it is within the exported arrival distance,
then requests locomotion idle for the exported wait time using a one-shot
physics timer.

## State machines

Entity locomotion, rotation, and behavior expose `request_state_change()`.
Each returns `true` if the requested state is active when the call returns,
including when it was already active. A missing FSM or current state returns `false`.

`core/state_machine/state.gd` defines the state interface:

- Input, frame, and physics update callbacks
- Entry and exit callbacks
- Completion and interruptibility
- A `finished` transition signal
- A `get_state_id()` method returning a stable `StringName`

`FSM` contains the implementation. It registers state descendants by ID,
validates IDs and the initial state, performs transitions, and emits the new
state ID.

It supports two execution styles:

- Automatic: Godot callbacks are forwarded directly to the active state.
- Manual: another component calls `handle_input()`, `update()`, and
  `physics_update()` at the desired point in its own update order.

Each concrete state script declares a `STATE_ID` constant, such as
`st_entity_locomotion_idle`. The FSM reads it through the state's
`get_state_id()` method and checks for missing or duplicate IDs at runtime.
Controllers reference the same constant when requesting a transition.
Older scenes can still load with their serialized `stateId` entries, which
Godot ignores.

## Weapon scene

`game/weapon/weapon.tscn` currently represents a shortsword:

```text
Weapon
├── TrailMarker
├── Handle
├── Sprite2D
├── CWeaponMovementRotation
│   └── MovementFSM
│       ├── Idle
│       ├── Return
│       └── Attack
├── Hitbox2D
│   └── CollisionShape2D
└── VisualTrailVelocity
    └── VisualTrailSegment template
```

The weapon becomes `top_level`, so its transform is simulated in global space
instead of rigidly inheriting the hand transform.

`CWeaponMovementRotation` owns the weapon's simulated position, linear
velocity, rotation, angular velocity, target point, and return status.

Its states are:

- `st_weapon_movement_idle` keeps the handle at the wielder's hand and adds small visual drag.
- `st_weapon_movement_attack` applies curve-shaped force toward a limited target point and
  curve-shaped torque toward the target rotation. Linear and angular damping,
  wielder-motion inheritance, and reach limiting remain part of the simulation.
- `st_weapon_movement_return` springs the displaced weapon back to the hand before idle resumes.

### Attack movement control

The attack state maps the active aim input into a target point inside a circle with radius
`targetReach`. The handle may move within `wReach`. Their maximum possible
separation is therefore `targetReach + wReach`, which maps handle-to-target
distance into the normalized `0..1` input used by the force curves.

Linear drive uses two designer-authored profiles:

- `distanceForceCurveBase`: the normal force profile without the controlled
  sweet-spot bonus.
- `distanceForceCurveBonus`: the force profile available during controlled
  movement.

The sampled profile is multiplied by `forceScale`, currently `3200.` by default,
and directed from the handle toward the target point. Linear damping opposes the
handle's simulated relative velocity, and final force is bounded by `maxForce`.

The state measures smoothed target velocity and compares its component along the
handle's movement direction with handle velocity. This produces a
`controlScore`. Stationary target input while the handle is moving is penalized.
The score blends the base and bonus force profiles, rewarding target motion that
remains consistent with the weapon swing while allowing curved input paths around
the control circle.

Attack rotation uses the same control score. The shortest signed angular error
is normalized from `0..PI` into `0..1` and samples:

- `distanceTorqueCurveBase`: the normal target-rotation torque profile.
- `distanceTorqueCurveBonus`: the controlled sweet-spot torque profile.

The selected profile is multiplied by `torqueScale`, currently `8000.` by
default, and signed toward the target rotation. Angular damping opposes the
integrated attack angular velocity using a damping coefficient inferred from
`torqueScale`, `PI`, movement inertia, and `drAng`. Torque caused by applying the
linear force at the offset handle is added before the combined result is bounded
by `maxTorque`.

The current shortsword scene assigns the same bonus Curve resource to force and
torque and likewise shares one base Curve resource. The script exposes separate
force and torque curve fields, so future weapon configurations may tune them
independently by assigning distinct resources.

After integration, handle position is limited to `wReach`. When that constraint
activates, the outward component of linear weapon velocity is removed so velocity
does not continue accumulating against the reach boundary.

`WeaponTargetVisualizer` displays the input target inside the control circle and
colors it from dark red at final linear force score `0.` to dark green at score
`1.`. The feedback therefore represents both velocity control quality and the
distance-dependent force profile.

Because child `_ready()` callbacks run before the parent's, the movement
component waits for `Weapon.ready` before reading the weapon's scene-owned
handle. Its physics processing remains disabled through an initialization flag
until this setup is complete.

The hitbox is monitored only while the movement state ID is `st_weapon_movement_attack`.

## Combat event flow

The current melee-hit path is:

```text
Weapon enters attack
  → Hitbox2D monitoring is enabled
  → Hitbox overlaps Hurtbox2D
  → CollisionInfo2D captures the shape pair
  → Contact geometry is computed
  → PhysicsCollisionInfo2D receives physical properties for both sides
  → PhysicsCollisionHandling2D calculates the impulse result
  → Weapon and target receive their collision responses
  → Weapon creates ImpactContext2D from the contact data
  → Hurtbox emits impact_received
  → Impact listeners create presentation responses
  → Weapon creates AttackContext from relative contact velocity
  → Hurtbox emits attack_received
```

`Hitbox2D` keeps a short per-hurtbox cooldown to suppress immediate repeated
hits. `Hurtbox2D` does not decide damage, movement, or presentation behavior;
it forwards typed attack, impact, and collision events to listeners.

`ImpactContext2D` is a general contact description rather than an attack-only
event. It carries the source, target, global contact position, target-to-source
normal, and both participants' pre-response contact-point velocities. This lets
presentation systems react to physical contact without depending on damage
rules.

Weapon damage is currently calculated as:

```text
WeaponStats.damage × relative contact velocity magnitude
```

`HealthComponent` listens to configured hurtboxes, subtracts received attack
damage, and reports health changes, applied damage, and depletion. The current
`BreakablePhysicsObject2D` removes itself when its health is depleted.

## Custom collision subsystem

`core/physics/collision/` contains the custom 2D contact pipeline:

- `CollisionInfo2D`: colliders, shapes, contact point, normal, and depth.
- `PhysicsCollisionInfo2D`: adds mass, inertia, velocities, restitution, and
  friction for both sides.
- `PhysicsCollisionHandling2D`: stateless push force, impulse and position-correction calculations.
- `PhysicsCollisionResult2D`: impulses, velocity changes, separation state,
  and positional corrections.
- `TunnellingDetection2D`: ray and swept-shape continuous collision queries.
- `TunnellingCheckInfo2D`: result data for continuous collision checks.

The solver accounts for linear and angular contact velocity, effective mass,
restitution, friction, angular impulse, and inverse-mass-weighted penetration
correction.

Tunnelling utilities exist but are not yet integrated into projectile or weapon
movement.

## Physics objects

`PhysicsObject2D` extends `RigidBody2D` and connects to its scene-owned hurtbox.
It can supply physics data to the custom solver and apply returned impulses.

Positional correction is accumulated and consumed from `_integrate_forces()`
rather than changing the rigid body's transform at an unsafe time.

An `Entity` with a direct child named `Hurtbox2D` listens for
`collision_impact_received_pcr2d`. Set the hurtbox's `hbOwner` to the entity
so the weapon can query its physics properties. The entity applies the target's
linear and angular velocity changes through locomotion and rotation.

## Visual trails

`VisualTrailVelocity` monitors a velocity-bearing owner. Above a threshold, it
adds points to an active `VisualTrailSegment`. Finished segments linger while a
small reusable segment pool permits a new trail to begin.

The child `VisualTrailSegment` in the weapon scene is a hidden template that is
duplicated for the pool. Its reference is scene-owned and accessed through a
unique node name.

`visual_trail_simple.gd` and the older `visual_trail_backu.gd` are alternative
or legacy implementations and are not used by the current weapon scene.

## Transient impact particles

The transient-particle system separates impact observation, spawn description,
effect ownership, and particle playback:

```text
Hurtbox2D.impact_received
  → ImpactParticleComponent2D
    → ParticleSpawnRequest2D
      → TransientParticleManager2D
        → TransientParticles2D
          → GPUParticles2D
```

`ImpactParticleComponent2D` is a target-owned response component. It listens to
an exported hurtbox and uses an exported transient-particle scene. For each
impact, it derives normalized intensity from relative contact speed, blends the
relative-velocity direction with the contact normal, and creates a
`ParticleSpawnRequest2D` containing the scene, global transform, and intensity.

`ParticleSpawnRequest2D` is a short-lived `RefCounted` value object. It keeps
per-spawn configuration out of the manager method signature and can gain new
configuration fields without changing the ownership flow.

The level contains one `TransientParticleManager2D`. It registers itself as the
active instance, validates each request, instantiates its scene, and retains all
active transient effects as children. It converts the requested world transform
to local coordinates before adding the effect, so `_ready()` sees the spawn pose.
It then resets physics interpolation at that pose, applies the request, and
starts emission.

Every particle scene used by the manager must have a `TransientParticles2D`
root with a configured one-shot `GPUParticles2D` child using a
`ParticleProcessMaterial`. The wrapper duplicates that process material for
each runtime effect, so intensity changes do not mutate the scene resource or
other active instances. Intensity interpolates the configured low- and
high-intensity velocity and spread multipliers. Finished effects emit their own
`finished` signal and normally free themselves, releasing the per-instance
material with the node.

The manager deliberately owns only creation and lifetime. Impact interpretation
belongs to response components, while parameter application belongs to the
particle effect. Additional impact responses can reuse the same request and
manager pipeline.

## Projectile casting and flight

Configure `CProjectileCaster` with an attacking entity, spawn marker and
projectile scene. It adds each instance to its assigned `ProjectileContainer`
or the first container in the level's `projectile_containers` group.
`cast_projectile(direction)` derives a destination 100 world units from the
marker. `cast_projectile_at(point)` derives a direction from the global point.
Both capture the attacker and its locomotion velocity in a fresh `ProjectileState`.

A `Projectile` root requires a `LifetimeTimer` child, an assigned `Hitbox2D`
and a `CProjectileMovementRotation` referencing the root. It hides and disables
hit detection on tree entry, then sets `top_level` in `_ready()`. Flight processing
and the lifetime timer start disabled. After adding the shot to the container,
the caster calls `initialize(state)` to initialize movement then rotation and
apply the global pose. If the shot is still active, `launch()` resets physics
interpolation, enables flight and hit detection, starts the timer and shows
the projectile. Each physics tick the component
advances elapsed time, steps movement then rotation, applies the global pose,
and queues the projectile for deletion if the state is finished.

Extend `ProjectileMovement` and
`ProjectileRotation` through `initialize(state)` and `step(state, delta)`.
Each resource writes its own position and velocity or angle and angular
velocity. Keep shot-specific parameters in `state.movementData` and
`state.rotationData` so resources can be shared.

Scene wiring, controller integration and hit handling are pending.

## Configuration and validation

Fixed internal scene nodes are accessed through unique names. Replaceable,
cross-component, and cross-scene collaborators remain exported.

Reusable configured nodes implement editor warnings for missing references,
resources, collision shapes, and other structural requirements.
These scripts use `@tool`, with gameplay lifecycle methods guarded by
`Engine.is_editor_hint()` so editor validation does not run the simulation.

Runtime assertions enforce required invariants, while public request methods
guard legitimate calls made before initialization.

## Current extension points

The clearest next systems to build on top of the existing architecture are:

- Enemy controllers that drive existing locomotion, rotation, and weapons
- A complete projectile scene using the existing movement and tunnelling types
- Multiple material- or impact-type-specific particle responses
- Reusable base entity scenes
- Authored world scenes and tilemaps
- Automated scene-instantiation and state-transition tests

