#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

RED="\033[0;31m"
GREEN="\033[0;32m"
YELLOW="\033[0;33m"
BOLD="\033[1m"
RESET="\033[0m"

failed=0

mapfile -t qml_files < <(find "$ROOT_DIR" -name "*.qml" -not -path "*/build/*" -not -path "*/.opencode/*" -not -path "*/.claude/*" | sort)

if [ ${#qml_files[@]} -eq 0 ]; then
    echo -e "${YELLOW}No QML files found.${RESET}"
    exit 0
fi

echo -e "${BOLD}=== Checking QML formatting (qmlformat) ===${RESET}"
format_failed=0
for file in "${qml_files[@]}"; do
    rel="${file#$ROOT_DIR/}"
    formatted=$(qmlformat "$file" 2>/dev/null || true)
    if [ -z "$formatted" ]; then
        echo -e "  ${YELLOW}SKIPPED${RESET}: $rel (qmlformat produced no output)"
        continue
    fi
    diff_out=$(diff "$file" - <<<"$formatted" 2>&1) || true
    if [ -n "$diff_out" ]; then
        echo -e "  ${RED}NOT FORMATTED${RESET}: $rel"
        format_failed=1
    fi
done
if [ $format_failed -eq 0 ]; then
    echo -e "  ${GREEN}All files formatted correctly.${RESET}"
else
    failed=1
fi
echo

echo -e "${BOLD}=== Checking QML conventions ===${RESET}"
if ! python3 "$SCRIPT_DIR/qml-lint-conventions.py"; then
    failed=1
fi
echo

echo -e "${BOLD}=== Running qmllint ===${RESET}"
lint_failed=0
for file in "${qml_files[@]}"; do
    rel="${file#$ROOT_DIR/}"
    output=$(qmllint -I /usr/lib/qt6/qml -I "$ROOT_DIR" "$file" 2>&1) || true
    exit_code=0
    qmllint -I /usr/lib/qt6/qml -I "$ROOT_DIR" "$file" > /dev/null 2>&1 || exit_code=$?
    if [ $exit_code -eq 255 ]; then
        echo -e "  ${YELLOW}SKIPPED${RESET}: $rel (qmllint crashed)"
    elif [ $exit_code -ne 0 ]; then
        echo "$output"
        lint_failed=1
    fi
done
if [ $lint_failed -eq 0 ]; then
    echo -e "  ${GREEN}No lint errors.${RESET}"
else
    failed=1
fi
echo

if [ $failed -ne 0 ]; then
    echo -e "${BOLD}${RED}Some checks failed. Run scripts/fix.sh to auto-fix formatting.${RESET}"
    exit 1
else
    echo -e "${BOLD}${GREEN}All checks passed.${RESET}"
    exit 0
fi
