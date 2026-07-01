# Plan 002: Fix bogus `install.sh` package name + broken README onboarding commands

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat 12c742f..HEAD -- scripts/install.sh README.md`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P1
- **Effort**: S
- **Risk**: LOW
- **Depends on**: none
- **Category**: dx
- **Planned at**: commit `12c742f`, 2026-07-01

## Why this matters

First-touch onboarding is broken. `install.sh` lists a package name with a typo
(`awwww` — one extra `w`; the real package is `awww`), which will abort
installation under `set -euo pipefail` for any user who doesn't already have it
installed. `README.md` references a script that doesn't exist
(`install-deps.sh`) and a syntactically invalid `git clone` command missing a
URL. Both are one-line fixes that unblock new users.

## Current state

**`scripts/install.sh:275`** — typo. The real package is `awww` (confirmed:
`paru -Qs awww` → `local/awww 0.12.1-1.1`, "An Answer to your Wayland Wallpaper
Woes"). The script has one extra `w`:

```
  awww          ← line 275; should be "awww" (3 w's, not 4)
  waypaper      ← line 276; correct
```

Under `set -euo pipefail` (`install.sh:1`), a verification loop will abort here
for anyone without `awww` already present.

**`README.md:13`** — references a nonexistent script:

```
Install all dependencies (Arch Linux): `./scripts/install-deps.sh`
```

The actual deps path is `./scripts/install.sh -d` (confirmed: `ls scripts/`
shows only `install.sh`; README's own line 29 says "For deps only:
`./scripts/install.sh -d`").

**`README.md:20`** — broken clone syntax:

```
git clone ~/.config/quickshell/Matushell
```

Missing any remote URL. The repo's origin is
`https://github.com/haikalllp/Matushell-Shell-priv` (`git remote -v`).

## Commands you will need

| Purpose      | Command                | Expected on success |
|--------------|------------------------|---------------------|
| Shell syntax | `bash -n scripts/install.sh` | exit 0         |
| Lint sanity  | `./scripts/check.sh`   | exit 0 (no QML changed) |

## Scope

**In scope** (the only files you should modify):
- `scripts/install.sh` (line 275: `awwww` → `awww`)
- `README.md` (lines 13 and 20)

**Out of scope** (do NOT touch):
- Any other package in the `PACMAN_PACKAGES` or `AUR_PACKAGES` arrays.
- The install.sh symlink/dependency/installation logic.
- Any `.lua`, `.qml`, or matugen config.

## Git workflow

- Branch: `advisor/002-install-readme-fixes`
- One commit for both fixes; message: `fix: correct awwww package typo and README onboarding commands`.
- Do NOT push or open a PR unless instructed.

## Steps

### Step 1: Fix the package name

**File**: `scripts/install.sh`

On line 275, change `awwww` to `awww` (remove one `w`). Leave all other packages
untouched.

**Verify**:
- `bash -n scripts/install.sh` → exit 0
- `grep -n "awwww" scripts/install.sh` → no match
- `grep -n "awww" scripts/install.sh` → exactly one match at line 275

### Step 2: Fix README install command

**File**: `README.md`

On line 13, replace:

```
Install all dependencies (Arch Linux): `./scripts/install-deps.sh`
```

with:

```
Install all dependencies (Arch Linux): `./scripts/install.sh -d`
```

**Verify**: `grep -n "install-deps" README.md` → no match.

### Step 3: Fix README clone URL

**File**: `README.md`

On line 20, replace:

```
git clone ~/.config/quickshell/Matushell
```

with:

```
git clone https://github.com/haikalllp/Matushell-Shell-priv ~/.config/quickshell/Matushell
```

**Verify**: read `README.md:18-23` and confirm the clone command is syntactically
valid git with a real URL.

## Test plan

No automated tests apply. Verification is the grep/bash commands in each step.

## Done criteria

Machine-checkable. ALL must hold:

- [ ] `grep -n "awwww" scripts/install.sh` → no match (the 5-char typo is gone)
- [ ] `grep -n "awww" scripts/install.sh` → one match (the 4-char correct name)
- [ ] `grep -n "install-deps" README.md` → no match
- [ ] `bash -n scripts/install.sh` → exit 0
- [ ] `git diff --stat` touches only `scripts/install.sh` and `README.md`
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- `install.sh:275` doesn't contain `awwww` (already fixed or the package list
  was restructured — re-check what the current typo is).
- The README's existing line 29 (`For deps only: ./scripts/install.sh -d`)
  doesn't exist — that's what step 2 mirrors, and if it's gone the `-d` flag may
  have been renamed.
- `git remote -v` shows a different origin URL than
  `https://github.com/haikalllp/Matushell-Shell-priv` — use the current remote.

## Maintenance notes

- If the repo is ever renamed/moved, update the clone URL again. The `-priv`
  suffix suggests this may be a private dev fork — if there's a public mirror,
  prefer that URL for the README.
