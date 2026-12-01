#!/usr/bin/env bash
set -euo pipefail

git config core.hooksPath .githooks

sudo chown vscode:vscode /home/vscode/.config/gh
