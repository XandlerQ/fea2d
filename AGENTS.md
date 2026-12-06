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
