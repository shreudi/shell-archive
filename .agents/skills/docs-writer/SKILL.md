---
name: docs-writer
description: Use when a unique problem was solved, a non-obvious pattern was discovered, or a design decision was made during feature work, debugging, or refactoring. Captures findings into categorized .agents/docs/ files.
---

# Docs Writer Skill

This skill guides recording and updating developer documentation inside `.agents/docs/`. These documents capture architectural rationale, performance findings, and Wayland constraints.

## 1. Where to Document

Use **[`.agents/docs/README.md`](../../docs/README.md)** as the single source of truth for all `.agents/docs/` categories (`architecture/`, `backend/`, `ui/`, `constraints/`) and `quickshell/Shaders/README.md`.

When adding a new doc file, register it in `.agents/docs/README.md` (both the index table and the AI Agent Task Routing Matrix).

## 2. Writing Conventions & Standards

1. **Agent Navigation Cards:** Always include an HTML comment navigation card at the very top of new/updated doc files:
   ```markdown
   <!--
   Agent Navigation Card:
   - Domain: <Short Domain Description>
   - Primary Code Locations: <File paths>
   - Key Symbols: <Key Types / Singletons>
   - Related Docs: <Cross-reference paths>
   -->
   ```
2. **Explain "Why", Not "What":** Code documents what happens. Documentation explains the structural decisions, failed attempts, compositor constraints, and performance trade-offs.
3. **No Pseudocode:** All code snippets must use actual `Theming` tokens, `MatusMotion` tokens, `MatusLogger` tags, and correct `qs.*` namespaces.
4. **Code is Source of Truth:** Never document speculative features. If code changes, update docs immediately to keep them 100% aligned.
5. **Cross-Linking:** Link between related architecture, backend, UI, and constraint docs using relative paths (e.g. `[performance.md](../constraints/performance.md)`).
