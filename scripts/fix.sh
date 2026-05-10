#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

BOLD="\033[1m"
GREEN="\033[0;32m"
YELLOW="\033[0;33m"
RESET="\033[0m"

mapfile -t qml_files < <(find "$ROOT_DIR" -name "*.qml" -not -path "*/build/*" -not -path "*/.opencode/*" -not -path "*/.claude/*" | sort)

if [ ${#qml_files[@]} -eq 0 ]; then
    echo "No QML files found."
    exit 0
fi

echo -e "${BOLD}=== Formatting QML files with qmlformat ===${RESET}"
for file in "${qml_files[@]}"; do
    rel="${file#$ROOT_DIR/}"
    formatted=$(qmlformat -n "$file" 2>/dev/null || true)
    if [ -z "$formatted" ]; then
        echo -e "  ${YELLOW}SKIPPED${RESET}: $rel (qmlformat produced no output)"
        continue
    fi
    echo "$formatted" > "$file"
    echo -e "  ${GREEN}Formatted${RESET}: $rel"
done
echo

echo -e "${BOLD}=== Fixing QML conventions ===${RESET}"
python3 "$SCRIPT_DIR/qml-lint-conventions.py" --fix
echo

echo -e "${BOLD}${GREEN}Done. Run scripts/check.sh to verify.${RESET}"
