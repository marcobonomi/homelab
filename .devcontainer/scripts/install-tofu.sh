#!/usr/bin/env bash
set -euo pipefail

# renovate: datasource=github-release-attachments depName=opentofu/opentofu
tag="v1.13.9"
sha256="b34b327cc1ef07178207b6f2cd1f5276537d3e5b7be316500f6dac50d4c0a857"
version="${tag#v}"
archive="tofu_${version}_linux_amd64.tar.gz"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/$archive" \
  "https://github.com/opentofu/opentofu/releases/download/${tag}/${archive}"
echo "${sha256}  $tmp/$archive" | sha256sum --check --strict -
tar -xzf "$tmp/$archive" -C "$tmp" tofu
sudo install -m 0755 "$tmp/tofu" /usr/local/bin/tofu
