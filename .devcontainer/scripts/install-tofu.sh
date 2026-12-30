#!/usr/bin/env bash
set -euo pipefail

# renovate: datasource=github-release-attachments depName=opentofu/opentofu
tag="v1.13.14"
sha256="6edc1135bf241ebed97821e0e818fdc0ce4e374e1650af6591002811b3a8b09c"
version="${tag#v}"
archive="tofu_${version}_linux_amd64.tar.gz"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/$archive" \
  "https://github.com/opentofu/opentofu/releases/download/${tag}/${archive}"
echo "${sha256}  $tmp/$archive" | sha256sum --check --strict -
tar -xzf "$tmp/$archive" -C "$tmp" tofu
sudo install -m 0755 "$tmp/tofu" /usr/local/bin/tofu
