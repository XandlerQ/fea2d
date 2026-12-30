# Repository Instructions

## File Modification Restrictions
- Only create, modify, rename, move, or delete `.gd` files unless the user explicitly authorizes changes to other file types.
- This restriction includes Godot scenes (`.tscn`), resources (`.tres`), project configuration, and other repository files.
- Relevant Markdown documentation is a standing exception during implementation: update `.md` files when the implemented change makes existing documentation incomplete or inaccurate.
- Reading any files for context is allowed.

## Git Restrictions
- Never execute Git commands, including read-only operations, unless the user explicitly requests a specific Git operation.

## Design vs. Implementation
- Treat design and implementation as separate activities.
- **Design:** When the user asks to design, plan, explore, or discuss a solution, provide recommendations and implementation approaches in chat only. Do not modify any files.
- **Implement:** file modification is allowed, if a design was discussed then follow it, otherwise implement the feature and explain the design in your response.
- If it is unclear whether the user wants design or implementation, ask for clarification before modifying files.

## Code Changes
- Make minimal, focused changes that directly address the user's request.
- Do not refactor, rename, or reorganize unrelated code.
- Follow existing code style, naming conventions, and architectural patterns.
- Prefer existing utilities and systems over introducing new abstractions.
- Do not add unnecessary complexity or speculative functionality.

## Documentation Synchronization
- Treat documentation synchronization as part of completing an implementation, not as an optional follow-up.
- After implementing a feature or behavioral change, inspect the relevant Markdown documentation and update descriptions of architecture, runtime flow, configuration, public interfaces, and extension points that are no longer accurate.
- Keep documentation scoped to behavior that is actually implemented. Do not document proposed, speculative, or unfinished behavior as current functionality.
- Prefer updating `docs/ARCHITECTURE.md` for implemented-system behavior, `docs/CODING_GUIDELINES.md` for development conventions, and `README.md` only for repository-level entry points or setup information.
- Documentation-only edits required by an implementation are allowed under the Markdown exception above and do not require separate permission.
- Design, planning, exploration, and discussion requests remain chat-only unless the user explicitly requests documentation changes.

## Behavior
- Inspect relevant code before making changes.
- Do not make assumptions about unclear requirements that could significantly affect the implementation. Ask for clarification instead.
- Do not implement additional features or improvements beyond the requested scope.
- If a task requires modifying restricted files, explain why and request permission before proceeding.
- Do not silently work around restrictions.

## Formatting
- For floating-point literals with no non-zero fractional digits, omit the trailing zero but preserve the decimal point (e.g., 3.0 → 3.).
- Do not end comments describing functions or variables with a period
- Use the full type-style initialization for variables, i.e. `var myVar: float = 0.`
- In general, use `camelCase` for variables and `snake_case` for functions

## Script Structure
- Follow the applicable project template and preserve every region in its original order, including empty regions
- For Node scripts, follow `util/script_templates/Node/template_node_defined_regions.gd`. Keep `Signals`, `Exports`, `State`, and `Methods`, with `System`, `Interface`, and `Private` nested under `Methods`
- For Resource field initializers, follow `util/script_templates/Node/template_resource_field_initializer.gd`. Preserve the lowercase `fields` region
- Use one blank line between functions, between unrelated groups of declarations, and between distinct steps within a function

## Comments and Naming
- Place a short `##` class description between `extends` and `class_name`. Explain the class's responsibility and any important effects it has on other objects
- By default, explain every variable with a short comment immediately above its declaration. Use `##` for member variables, including private state, exports, and `@onready` references. Use `#` for local variables
- Document signals, enums, enum values, and public methods with `##`. Explain private helpers and engine callbacks when their purpose or timing needs clarification
- Prefix variables intended solely for internal use with `_`, as in `_pendingForce`. When intended access is unclear, keeping the variable public is fine

## Assertions and Editor Validation
- Give every assertion a descriptive failure message identifying the owning class and the requirement that failed. Use the exact three-line layout below, including parentheses around the message and a closing parenthesis on its own line

  ```gdscript
  assert(sightArea != null,
  	("Sight area of CEntityPerception must be non null.")
  )
  ```

- In `_ready()`, group required-reference assertions after any editor guard and before runtime setup. Separate validation, signal connections, and initial state setup with blank lines
- When a script clearly depends on Inspector assignments and missing assignments could cause incorrect behavior, use `@tool` and implement `_get_configuration_warnings()` to identify missing assignments. Guard runtime-only callbacks with `Engine.is_editor_hint()` so they return early in the editor
