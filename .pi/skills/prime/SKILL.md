---
name: prime
allowed-tools: Bash, Read
description: Load context for a new agent session by analyzing codebase structure, documentation and README
---

# Prime

Run the commands under the `Execute` section to gather information about the project, and then review the files listed under `Read` to understand the project's purpose and functionality then `Report` your findings.

## Execute
- `git ls-files`

## Read
- AGENTS.md
- docs/ui/design-tokens.md
- docs/ui/components.md
- docs/architecture/system-services.md
- docs/constraints/gotchas.md
- docs/constraints/performance.md
- docs/architecture/startup-and-boot.md

## Report

- Provide a summary of your understanding of the project
Note that this is only to get you to understand the current project, there are more docs in docs/ make sure to read them later (not in this report) when user ask about a specific question and implementation as they might be relevant.
