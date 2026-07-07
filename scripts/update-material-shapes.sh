#!/usr/bin/env bash
# Refresh the vendored rounded-polygon-qmljs library under
# Components/Shapes/vendor/. Files are synced verbatim from upstream so the
# vendor directory can be diffed against the original repo at any time.
#
# Usage: ./scripts/update-material-shapes.sh [ref]
#   ref — git ref to fetch (branch, tag, or commit SHA). Default: main
#
# After running, review the diff and commit the changes.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
VENDOR_DIR="$ROOT_DIR/Components/Shapes/vendor"
UPSTREAM_URL="https://github.com/end-4/rounded-polygon-qmljs"
REF="${1:-main}"

if [ ! -d "$VENDOR_DIR" ]; then
    echo "Error: vendor directory not found at $VENDOR_DIR" >&2
    exit 1
fi

TMP_DIR="$(mktemp -d /tmp/material-shapes.XXXXXX)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Cloning $UPSTREAM_URL @ $REF..."
git clone --depth 1 --branch "$REF" "$UPSTREAM_URL" "$TMP_DIR/repo" >&2

SHA="$(git -C "$TMP_DIR/repo" rev-parse HEAD)"
SHORT_SHA="$(git -C "$TMP_DIR/repo" rev-parse --short HEAD)"
TODAY="$(date +%Y-%m-%d)"

# Capture the previous SHA for the diff message
OLD_SHA=""
if [ -f "$VENDOR_DIR/UPSTREAM_SHA" ]; then
    OLD_SHA="$(grep -E '^Pinned commit:' "$VENDOR_DIR/UPSTREAM_SHA" | awk '{print $3}' || true)"
fi

echo "Syncing files into $VENDOR_DIR..."
# Wipe the tracked JS/QML/LICENSE/README content (preserve UPSTREAM_SHA).
find "$VENDOR_DIR" -mindepth 1 \
    ! -name 'UPSTREAM_SHA' \
    -delete
rsync -a \
    --exclude='.git' \
    --exclude='.gitignore' \
    --exclude='example.qml' \
    --exclude='example-squircle.qml' \
    "$TMP_DIR/repo/" "$VENDOR_DIR/"

cat > "$VENDOR_DIR/UPSTREAM_SHA" <<EOF
end-4/rounded-polygon-qmljs
$UPSTREAM_URL

Pinned commit: $SHA ($REF)
Vendored: $TODAY

These files are tracked verbatim (no local modifications) so they can be
refreshed by \`scripts/update-material-shapes.sh\`. Do not edit by hand;
contribute fixes upstream and re-run the update script.

Licensed under Apache License 2.0 (see LICENSE).
EOF

echo
echo "Updated Components/Shapes/vendor/ from $UPSTREAM_URL"
if [ -n "$OLD_SHA" ] && [ "$OLD_SHA" != "$SHA" ]; then
    echo "  ${OLD_SHA:0:7} -> $SHORT_SHA"
elif [ -n "$OLD_SHA" ]; then
    echo "  still at $SHORT_SHA (no upstream change)"
else
    echo "  pinned at $SHORT_SHA"
fi
echo
echo "Review with: git diff Components/Shapes/vendor/"
echo "Then commit: git add Components/Shapes/vendor/ && git commit"
