#!/usr/bin/env bash
set -euo pipefail

# renovate: datasource=github-release-attachments depName=FiloSottile/age
tag="v1.3.2"
sha256="cbe24006683f8eb669266162894b9a522a1af52f2665fbc63a4bb032ed26ac10"
version="${tag#v}"
archive="age-v${version}-linux-amd64.tar.gz"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/$archive" \
  "https://github.com/FiloSottile/age/releases/download/${tag}/${archive}"
echo "${sha256}  $tmp/$archive" | sha256sum --check --strict -
tar -xzf "$tmp/$archive" -C "$tmp" age/age age/age-keygen
sudo install -m 0755 "$tmp/age/age" "$tmp/age/age-keygen" /usr/local/bin/
