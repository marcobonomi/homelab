#!/usr/bin/env bash
set -euo pipefail

# renovate: datasource=github-release-attachments depName=opentofu/opentofu
tag="v1.13.13"
sha256="a3abfbe70027d0fe860b3c47d8fb4cdc7c306a74cc7ffaf1761cd7a99234088f"
version="${tag#v}"
archive="tofu_${version}_linux_amd64.tar.gz"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/$archive" \
  "https://github.com/opentofu/opentofu/releases/download/${tag}/${archive}"
echo "${sha256}  $tmp/$archive" | sha256sum --check --strict -
tar -xzf "$tmp/$archive" -C "$tmp" tofu
sudo install -m 0755 "$tmp/tofu" /usr/local/bin/tofu
