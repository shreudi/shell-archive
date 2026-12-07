# Glossary

Domain and design vocabulary for Matushell. Architecture terms follow the codebase-design skill (module / interface / implementation / depth / seam / adapter / leverage / locality); this file records the project-specific names.

## Settings Hub

**Config-owned row** — A settings row (`MatusToggleRow`, `MatusSliderRow`, `MatusStepperRow`, `MatusTextInputRow`) that declares an opt-in `configKey` (dot path relative to `MatusConfig`) and optionally a `defaultValue`. The row module then owns the config write, the `"Set"` log line, and reset-to-default; the page keeps only declarative read bindings and side-effect handlers. Introduced when rows became the single source of truth for their settings fact (see `.agents/docs/ui/components.md` §4.8).

**Config path seam** — `MatusConfig.pathValue(path)` / `MatusConfig.setPathValue(path, value)` / `MatusConfig.commitPathValue(path, value, reset)`: the single dot-path access seam into the config tree. `commitPathValue` is the write + `"Set"`-log call used by config-owned rows and the Hub search results view. Unknown paths warn once (reads and writes alike) and no-op. Lint and search metadata validate against it.

**Edge run** — The maximal sequence of visible connected children (`connected !== undefined`) between two visible non-connected children in a Hub page's content column. `HubPageBase._updateEdges()` derives `first`/`last` from these runs, so pages never declare group edges on direct children. Hub pages must not set `first`/`last` on direct children; only rows nested inside wrapper items keep manual flags. (`HubSectionHeader.first` is a different, page-level spacing semantic and is unaffected.)

**Search metadata** — The Hub search index: chapter-colocated singletons (`Pages/*/SearchMeta.qml`, e.g. `BarSearchMeta`) each exposing `entries`, one per settings row plus one `nav` entry per page. `HubSearchResultsView` concatenates them and runs the query match; `scripts/dev/check-search-meta.py` guards the seam (required fields, icons, configKey validity, duplicates). Nav entries derive their icon from `HubChapters` instead of restating it.
