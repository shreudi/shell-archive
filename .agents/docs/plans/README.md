<!--
Agent Navigation Card:
- Domain: How to write, structure, and maintain plans in `.agents/docs/plans/`
- Key Symbols: Check, Revisit, Landed already
- Related Docs: .agents/docs/README.md
- Relevant Skills: docs-writer, codebase-design
-->

# Writing Plans in Matushell

Plans in `.agents/docs/plans/` are living execution guides, not permanent reference docs. Keep them concise, verifiable, and easy for a fresh agent session to pick up.

## Required Structure

1. **Agent Navigation Card** at the top (`Domain`, `Key Symbols`, `Related Docs`, `Relevant Skills`).
2. **Ordering rationale & "Landed already" tracker**: briefly explain why items are sequenced as they are, and list completed items with their commit SHA or verification command so future sessions don't re-tread landed work.
3. **Prioritized sections** in this order:
   - **Do first** — small diffs, low risk (quick wins)
   - **Big rocks** — schedule a dedicated session, don't start between features
   - **Worth exploring** — bounded payoff, do when convenient
   - **Defer / Avoid** — explicit list of what not to touch yet and why
4. **Per-item `Check:` and `Revisit:`**:
   - `Check:` — a concrete `grep` / `rg` / `wc` command to verify current state before acting (if it comes back empty, the work may already be done).
   - `Revisit:` — a concrete implementation path naming the target files, symbols, and invariants.

## Lifecycle

Delete or archive completed plans once their items have landed so `.agents/docs/plans/` stays lean.
