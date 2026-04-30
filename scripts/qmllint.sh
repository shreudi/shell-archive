#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "Running qmllint on Matushell..."

ERRORS=0
while IFS= read -r file; do
  OUTPUT=$(/usr/bin/qmllint "$file" 2>&1)
  if [ -n "$OUTPUT" ]; then
    echo "$file:"
    echo "$OUTPUT"
    ERRORS=1
  fi
done < <(find "$PROJECT_DIR" \
  -name "*.qml" \
  -not -path "*/node_modules/*" \
  -not -path "*/.opencode/*")

if [ "$ERRORS" -eq 0 ]; then
  echo "Done. No issues found."
else
  echo "Issues found. Fix above errors."
  exit 1
fi
