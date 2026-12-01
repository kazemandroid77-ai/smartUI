#!/usr/bin/env bash
set -Eeuo pipefail
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
IMAGE="${1:-}"
[[ -n "$IMAGE" ]] || fail "Usage: $0 image.img"
[[ -f "$IMAGE" && ! -L "$IMAGE" ]] || fail "Expected a regular image file"
for c in sfdisk losetup udevadm cryptsetup blkid sha256sum; do command -v "$c" >/dev/null || fail "Missing command: $c"; done
[[ -f "$IMAGE.sha256" ]] || fail "Missing SHA256 file"
(cd "$(dirname "$IMAGE")" && sha256sum --check "$(basename "$IMAGE").sha256")
sfdisk --verify "$IMAGE"
LOOP="$(losetup --find --show --read-only --partscan "$IMAGE")"
cleanup() { losetup -d "$LOOP"; }
trap cleanup EXIT
udevadm settle
[[ -b "$LOOP"p1 && -b "$LOOP"p2 && -b "$LOOP"p3 ]] || fail "Expected three partitions"
[[ "$(blkid -s TYPE -o value "$LOOP"p1)" == vfat ]] || fail "ESP is not FAT"
[[ "$(blkid -s TYPE -o value "$LOOP"p2)" == ext4 ]] || fail "/boot is not ext4"
[[ "$(blkid -s TYPE -o value "$LOOP"p3)" == crypto_LUKS ]] || fail "Root partition is not LUKS"
cryptsetup luksDump "$LOOP"p3 >/dev/null
printf 'Structural validation passed; boot remains unverified.\n'
