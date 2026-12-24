#!/usr/bin/env bash
set -euo pipefail

# renovate: datasource=github-release-attachments depName=FiloSottile/age
tag="v1.4.0"
sha256="63d2f666efd5456eff86c956449ecb322f2b6eb6c5a5af4714ebb318650867cd"
version="${tag#v}"
archive="age-v${version}-linux-amd64.tar.gz"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/$archive" \
  "https://github.com/FiloSottile/age/releases/download/${tag}/${archive}"
echo "${sha256}  $tmp/$archive" | sha256sum --check --strict -
tar -xzf "$tmp/$archive" -C "$tmp" age/age age/age-keygen
sudo install -m 0755 "$tmp/age/age" "$tmp/age/age-keygen" /usr/local/bin/
