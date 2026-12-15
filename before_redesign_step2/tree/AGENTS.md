# Agent Instructions

- Start every task from `docs/AGENT_CONTEXT.md` and the relevant skill in `.agents/skills/<name>/SKILL.md`.
- Open only the files listed for your task. Do not scan or read the whole repository.
- Documentation index: `docs/README.md`.
- Run every Godot test headless (`--headless`); never open a visible game window or use a phone for testing.
- Each task gets its own document `docs/tasks/NNN-<slug>.md` (what was done, why, files touched, how to test headless, problems and fixes, results), linked from `docs/tasks/README.md`.
- A reusable procedure from a task gets its own skill in `.agents/skills/<name>/SKILL.md`. Skills and docs stay separate files.
- Commit and push to `main` progressively as each piece lands. Normal commits only.
- Docs describe only code and the system.
