---
name: prime
allowed-tools: Bash, Read
description: Load context for a new agent session by analyzing codebase structure, documentation and README
---

# Prime Skill

Run the commands under the `Execute` section to gather information about the project, and then review the files listed under `Read` to understand the project's purpose and functionality then `Report` your findings.

## Execute
- `git status`

## Read
- `AGENTS.md`
- `docs/README.md`
- `docs/constraints/performance.md`
- `docs/constraints/gotchas.md`
- `docs/backend/architecture.md`
- `docs/architecture/unified-shell.md`
- `docs/architecture/system-services.md`
- `docs/ui/design-tokens.md`
- `docs/ui/components.md`

## Report

- Provide a concise summary of your understanding of the project, architecture, backend daemon, and key constraints.
- Note that this is only to prime initial understanding; consult specific docs in `docs/` and skills in `.agents/skills/` when working on specialized tasks.
