#!/usr/bin/env bash
set -euo pipefail

# renovate: datasource=github-release-attachments depName=gitleaks/gitleaks
tag="v8.30.1"
sha256="551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb"
version="${tag#v}"
archive="gitleaks_${version}_linux_x64.tar.gz"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/$archive" \
  "https://github.com/gitleaks/gitleaks/releases/download/${tag}/${archive}"
echo "${sha256}  $tmp/$archive" | sha256sum --check --strict -
tar -xzf "$tmp/$archive" -C "$tmp" gitleaks
sudo install -m 0755 "$tmp/gitleaks" /usr/local/bin/gitleaks
