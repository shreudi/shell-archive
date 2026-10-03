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
- `.agents/docs/README.md`
- `.agents/docs/constraints/performance.md`
- `.agents/docs/constraints/gotchas.md`
- `.agents/docs/backend/architecture.md`
- `.agents/docs/architecture/unified-shell.md`
- `.agents/docs/architecture/system-services.md`
- `.agents/docs/ui/design-tokens.md`
- `.agents/docs/ui/components.md`

## Report

- Provide a concise summary of your understanding of the project, architecture, backend daemon, and key constraints.
- Note that this is only to prime initial understanding; consult specific docs in `.agents/docs/` and skills in `.agents/skills/` when working on specialized tasks.
