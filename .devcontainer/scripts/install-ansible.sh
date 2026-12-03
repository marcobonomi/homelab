#!/usr/bin/env bash
set -euo pipefail

venv="/opt/ansible"

python3 -m venv "$venv"
# Main packages pinned by version; their dependencies are not pinned (ADR 8).
"$venv/bin/pip" install --no-cache-dir ansible-core==2.22.0 ansible-lint==26.11.0
