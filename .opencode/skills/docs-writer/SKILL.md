---
name: docs-writer
description: Use when a unique problem was solved, a non-obvious pattern was discovered, or a design decision was made during feature work or debugging. Captures the "why" and "how" into local docs/ so future work doesn't repeat the same investigation. Only writes to docs/ — never modifies code.
---

# Docs Writer Skill

This skill guides writing and updating local documentation in `docs/`. These docs encode the author's design decisions, non-obvious findings, and reusable patterns specific to Matushell. They are NOT suggestions — they are institutional memory.

## When to Write

Write or update a doc when any of these happen:

| Trigger | Example |
|---|---|
| Solved a non-obvious bug | Quickshell Loader scope issue — `id:` not accessible from Repeater delegates inside loaded components |
| Discovered a pattern worth remembering | Overshoot buffer needs asymmetric sizing for swipeable popups |
| Made a design decision with tradeoffs | Using effects curves for collapse instead of spatial to avoid height clamping at 0 |
| Found a Quickshell API behavior that isn't obvious | `PwObjectTracker` required for reactive Pipewire property bindings |
| Built a reusable pattern others will need | Jelly-drop bezier path for hugging screen edges |
| Spent time investigating a constraint | `layer.enabled` on `Shape.CurveRenderer` breaks anti-aliasing |
| Worked around a platform limitation | `bluetoothctl` via Process is more reliable than QS Bluetooth API for connection state |

### When NOT to write

- **Generic QML/Qt knowledge** — "How `Behavior` works", "What `Connections` does". This is in official docs.
- **Temporary workarounds** without lasting value — a hack you plan to remove next week.
- **Things already well-covered in existing docs** — update the existing doc instead.
- **Code that speaks for itself** — simple property bindings, straightforward layouts.
- **External tool documentation** — how nmcli works, how ddcutil works. Link to their docs instead.

**Rule of thumb:** If you had to spend more than 10 minutes figuring something out, or if you tried an approach that didn't work and had to pivot, document it. The failed approach is as valuable as the working one — it prevents someone from trying the same dead end.

## What to Document

### Focus on the "why", not the "what"

Code shows *what* happens. Docs explain *why* it's done that way.

**Bad** (states the obvious):
```
The Audio service uses Pipewire to get volume.
```

**Good** (explains the reasoning):
```
Previously polled `wpctl` via Process every 3 seconds. Now uses Pipewire + PwObjectTracker
for reactive volume/mute properties — zero Process spawns, instant response to changes.
Every Process spawn is a fork+exec that stalls the QML main thread.
```

### Required elements

1. **Problem or context** — What situation led to this? What was tried first?
2. **Solution or pattern** — The working approach, with enough detail to reproduce
3. **Constraints and gotchas** — Things that don't work, edge cases, platform-specific behavior
4. **Code examples** — Using actual Matushell tokens and imports, not pseudocode

### Optional elements (include when relevant)

- **Failed approaches** — What didn't work and why (saves future investigation time)
- **Tradeoffs** — Why this approach was chosen over alternatives
- **Performance notes** — If the pattern has performance implications
- **Platform-specific behavior** — Differences between laptop/desktop, Hyprland versions, etc.

## Where to Put It

### Decision flowchart

```
Is there an existing doc that covers this domain?
│
├── YES → Update the existing doc
│   ├── Add a new section if it's a distinct topic
│   ├── Add to an existing section if it's closely related
│   └── Never duplicate content that's already there
│
└── NO → Create a new doc
    ├── Use a descriptive kebab-case name (e.g. panel-swipe-buffer.md)
    ├── Check the naming pattern against existing docs
    └── Add to the docs table in AGENTS.md "Skills & Documentation" section
```

### Existing doc domain map

| Doc | Domain | Add to it when |
|-----|--------|---------------|
| `design-tokens.md` | Token system, scale rules | Adding new tokens, changing scale behavior |
| `global-animation.md` | Animation tokens, patterns, guidelines | New animation patterns, changes to motion system |
| `components.md` | Shared component API | New components, API changes to existing components |
| `bar.md` | Bar layout, widget system, positioning | Bar configuration changes, new widget patterns |
| `panel-height-animation.md` | Panel height management, clipping | New panel height patterns, clipping issues |
| `system-integration.md` | QS API integration, external tools | New service integrations, API discovery |
| `performance.md` | QML thread budget, optimization | New performance findings, optimization patterns |
| `m3-specs.md` | Raw M3 spec reference | New M3 spec values needed |
| `panel-swipe-buffer.md` | Surface padding for overshoot/swipe | New buffer patterns, edge cases |
| `hugging-shape.md` | Jelly-drop bezier screen edges | Shape path changes, new curve patterns |

### New doc naming

Use kebab-case, descriptive, domain-specific:

```
docs/quickshell-api-gotchas.md      # QS API behaviors that aren't obvious
docs/osd-architecture.md            # If OSD grows complex enough to need its own doc
docs/notification-patterns.md       # If notification system patterns get complex
```

Don't create docs that are too broad or overlap with existing ones:
```
docs/qml-tips.md        # Too broad — file-specific findings go in relevant docs
docs/services.md         # Overlaps with system-integration.md and code-structure skill
```

## Writing Conventions

### Follow the existing format

Every doc follows this structure:

```markdown
## Title

One-line description of what this doc covers and why it exists.

### When to read / When to use

- Bullet list of scenarios when someone should read this doc

---

### Section headers

Content organized by topic, with:

- **Problem/context first** — explain the situation
- **Solution/pattern** — the working approach
- **Code examples** — real QML with Matushell tokens
- **Gotchas** — things to watch out for
```

### Code examples

All code examples must use actual Matushell conventions:

- `Theming.*` tokens — never hardcoded visual values
- `MatusLogger.log("Tag", ...)` — never `console.log`
- Correct import paths (`qs.Core`, `qs.Components`, `qs.Services`)
- Real component names (`MatusButton`, not `Button`)

### Reference specific files

Point to exact file paths and line numbers when relevant:
```
The pattern is implemented in `Components/MatusDetailHost.qml:47`.
See `Modules/ControlCenter/ControlCenter.qml` for the consumption example.
```

### Be concise

Docs are read during implementation, not leisurely. Every sentence should earn its place:
- Use tables over paragraphs for structured data
- Use code blocks over prose descriptions for technical patterns
- Use bullet lists over inline text for enumerations
- Avoid restating what the code already shows — explain what the code cannot

### Inline comments in code

Inline comments (`//`) in QML files serve the same purpose as docs — they explain *why* something is done. When adding inline comments:
- Explain the reasoning, not the mechanics
- Reference the doc if a longer explanation exists: `// See docs/panel-swipe-buffer.md section 2`
- Never remove existing inline comments — they encode author intent

## Update vs Create Checklist

Before writing, always check existing content:

1. **Search existing docs** — `grep` the `docs/` directory for keywords related to the topic
2. **Check if the topic fits an existing doc** — most findings extend an existing doc
3. **If updating:**
   - Add the new section at the right logical position
   - Don't duplicate content — cross-reference instead
   - Keep the existing formatting and section structure
4. **If creating a new doc:**
   - Use kebab-case naming
   - Follow the standard format (title, when to read, sections)
   - Add the new doc to the table in `AGENTS.md` under "Skills & Documentation"
   - Add the `### When to read` mapping row with a clear trigger description

## Review Checklist

Before finishing a doc update:

- [ ] Code examples use `Theming.*` tokens (no hardcoded values)
- [ ] File paths referenced actually exist
- [ ] No duplication with content in other docs or skills
- [ ] Writing is concise — every sentence earns its place
- [ ] The "why" is documented, not just the "what"
- [ ] Failed approaches or gotchas are included if relevant
- [ ] If a new doc was created, it's listed in `AGENTS.md` Skills & Documentation table
