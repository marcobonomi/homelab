#!/usr/bin/env bash
set -euo pipefail

# renovate: datasource=github-release-attachments depName=getsops/sops
tag="v3.13.3"
sha256="e5bec3346a873ae91d871550f3e698c1aad962aff462a080e40f25fde17fef6b"
version="${tag#v}"
binary="sops-v${version}.linux.amd64"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/$binary" \
  "https://github.com/getsops/sops/releases/download/${tag}/${binary}"
echo "${sha256}  $tmp/$binary" | sha256sum --check --strict -
sudo install -m 0755 "$tmp/$binary" /usr/local/bin/sops
