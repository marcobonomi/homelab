#!/usr/bin/env bash
set -euo pipefail

version="3.13.3"
sha256="e5bec3346a873ae91d871550f3e698c1aad962aff462a080e40f25fde17fef6b"
binary="sops-v${version}.linux.amd64"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/$binary" \
  "https://github.com/getsops/sops/releases/download/v${version}/${binary}"
echo "${sha256}  $tmp/$binary" | sha256sum --check --strict -
sudo install -m 0755 "$tmp/$binary" /usr/local/bin/sops
