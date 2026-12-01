#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(git rev-parse --show-toplevel)"
PACKAGE_LIST="$ROOT/build/image-builder/host-packages.txt"
CACHE_DIR="$ROOT/.cache/apt/archives"
[[ -f "$PACKAGE_LIST" ]] || { echo "Missing package manifest: $PACKAGE_LIST" >&2; exit 1; }
mkdir -p "$CACHE_DIR/partial"
sudo apt-get -o "Dir::Cache::archives=$CACHE_DIR" -o "Dir::Cache::archives::partial=$CACHE_DIR/partial" update
mapfile -t packages < <(grep -Ev '^[[:space:]]*(#|$)' "$PACKAGE_LIST")
(("${#packages[@]}" > 0)) || { echo "Host package manifest is empty" >&2; exit 1; }
sudo apt-get -o "Dir::Cache::archives=$CACHE_DIR" -o "Dir::Cache::archives::partial=$CACHE_DIR/partial" install --yes --no-install-recommends "${packages[@]}"
