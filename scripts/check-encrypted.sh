#!/usr/bin/env bash
# Rejects files that must be encrypted but are not (ADR 5).
# --staged checks the index (pre-commit); without it, every tracked file (CI).
set -euo pipefail

if [[ "${1:-}" == "--staged" ]]; then
  list() { git diff --cached --name-only -z --diff-filter=ACMR -- "$@"; }
  content() { git show ":$1"; }
else
  list() { git ls-files -z -- "$@"; }
  content() { cat -- "$1"; }
fi

failed=0

# SOPS adds a top-level "sops:" key; the root .sops.yaml is its configuration.
while IFS= read -r -d '' file; do
  if ! content "$file" | grep -q '^sops:'; then
    echo "not encrypted with SOPS: $file" >&2
    failed=1
  fi
done < <(list '*.sops.yaml' ':(exclude).sops.yaml')

exit "$failed"
