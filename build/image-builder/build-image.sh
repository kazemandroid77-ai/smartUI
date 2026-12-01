#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || fail "Missing command: $1"; }
ROOT="$(git rev-parse --show-toplevel)"
# shellcheck source=build/image-builder/config.env
source "$ROOT/build/image-builder/config.env"
[[ -n "$IMAGE_PATH" ]] || fail "IMAGE_PATH is empty"
[[ -n "$LUKS_PASSPHRASE_FILE" && -s "$LUKS_PASSPHRASE_FILE" ]] || fail "Set LUKS_PASSPHRASE_FILE to a non-empty protected file"
[[ "$IMAGE_PATH" != /dev/* && "$IMAGE_PATH" != *".."* ]] || fail "IMAGE_PATH must be a safe file path"
[[ $EUID -eq 0 ]] || fail "Run as root"
for c in truncate parted losetup udevadm mkfs.vfat mkfs.ext4 cryptsetup pvcreate vgcreate lvcreate vgchange mmdebstrap mount umount chroot blkid sha256sum; do need "$c"; done
cd "$ROOT"
mkdir -p "$(dirname "$IMAGE_PATH")" "$ROOT/.cache/mmdebstrap"
IMAGE_PATH="$(realpath -m "$IMAGE_PATH")"
[[ ! -e "$IMAGE_PATH" ]] || fail "Refusing to overwrite existing image"
WORK="$(mktemp -d)"
LOOP=""
OPEN=0
VG_CREATED=0
MNT="$WORK/root"
cleanup() {
  set +e
  mountpoint -q "$MNT/boot/efi" && umount "$MNT/boot/efi"
  mountpoint -q "$MNT/boot" && umount "$MNT/boot"
  for p in dev proc sys run; do mountpoint -q "$MNT/$p" && umount -R "$MNT/$p"; done
  mountpoint -q "$MNT" && umount "$MNT"
  (( VG_CREATED )) && vgchange -an smartui-vg
  (( OPEN )) && cryptsetup close smartui-crypt
  [[ -n "$LOOP" ]] && losetup -d "$LOOP"
  rm -rf "$WORK"
}
trap cleanup EXIT
truncate -s "$IMAGE_SIZE" "$IMAGE_PATH"
parted -s "$IMAGE_PATH" mklabel gpt
parted -s "$IMAGE_PATH" mkpart ESP fat32 1MiB 1025MiB
parted -s "$IMAGE_PATH" set 1 esp on
parted -s "$IMAGE_PATH" name 1 EFI
parted -s "$IMAGE_PATH" mkpart BOOT ext4 1025MiB 2561MiB
parted -s "$IMAGE_PATH" name 2 boot
parted -s "$IMAGE_PATH" mkpart CRYPT 2561MiB 100%
parted -s "$IMAGE_PATH" name 3 cryptroot
LOOP="$(losetup --find --show --partscan "$IMAGE_PATH")"
udevadm settle
[[ -b "${LOOP}p1" && -b "${LOOP}p2" && -b "${LOOP}p3" ]] || fail "Loop partition devices unavailable"
mkfs.vfat -F 32 -n SMARTUI_EFI "${LOOP}p1"
mkfs.ext4 -F -L SMARTUI_BOOT "${LOOP}p2"
cryptsetup luksFormat --type luks2 --batch-mode --key-file "$LUKS_PASSPHRASE_FILE" "${LOOP}p3"
cryptsetup open "${LOOP}p3" smartui-crypt --key-file "$LUKS_PASSPHRASE_FILE"
OPEN=1
pvcreate --yes /dev/mapper/smartui-crypt
vgcreate smartui-vg /dev/mapper/smartui-crypt
VG_CREATED=1
lvcreate --yes -l 100%FREE -n root smartui-vg
mkfs.ext4 -F -L SMARTUI_ROOT /dev/smartui-vg/root
mkdir -p "$MNT"
mount /dev/smartui-vg/root "$MNT"
mkdir -p "$MNT/boot/efi"
mount "${LOOP}p2" "$MNT/boot"
mount "${LOOP}p1" "$MNT/boot/efi"
mmdebstrap --architectures=amd64 --variant=minbase --cache-dir="$ROOT/.cache/mmdebstrap" --include=systemd-sysv,linux-image-amd64,grub-efi-amd64,grub-efi-amd64-bin,cryptsetup,cryptsetup-initramfs,lvm2,initramfs-tools,locales,network-manager,ca-certificates "$DEBIAN_SUITE" "$MNT" "$DEBIAN_MIRROR"
ROOT_UUID="$(blkid -s UUID -o value /dev/smartui-vg/root)"
CRYPT_UUID="$(cryptsetup luksUUID "${LOOP}p3")"
ESP_UUID="$(blkid -s UUID -o value "${LOOP}p1")"
BOOT_UUID="$(blkid -s UUID -o value "${LOOP}p2")"
printf 'smartui-crypt UUID=%s none luks,initramfs\n' "$CRYPT_UUID" > "$MNT/etc/crypttab"
cat > "$MNT/etc/fstab" <<EOF
UUID=$ROOT_UUID / ext4 defaults,noatime 0 1
UUID=$BOOT_UUID /boot ext4 defaults 0 2
UUID=$ESP_UUID /boot/efi vfat umask=0077 0 1
EOF
printf '%s\n' "$HOSTNAME" > "$MNT/etc/hostname"
mkdir -p "$MNT/etc/default/grub.d"
printf 'GRUB_CMDLINE_LINUX="root=/dev/mapper/smartui-vg-root"\nGRUB_DISABLE_OS_PROBER=true\n' > "$MNT/etc/default/grub.d/smartui.cfg"
for p in dev proc sys run; do mkdir -p "$MNT/$p"; mount --rbind "/$p" "$MNT/$p"; mount --make-rslave "$MNT/$p"; done
chroot "$MNT" /bin/bash -Eeuo pipefail <<'CHROOT'
printf 'en_US.UTF-8 UTF-8\n' > /etc/locale.gen
locale-gen
ln -sf /usr/share/zoneinfo/Etc/UTC /etc/localtime
update-initramfs -u -k all
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=SmartUI --removable --no-nvram
update-grub
passwd -l root
CHROOT
cat > "$IMAGE_PATH.manifest.txt" <<EOF
project=Smart UI OS
suite=$DEBIAN_SUITE
architecture=amd64
partition_layout=GPT;1GiB-ESP;1.5GiB-boot;remaining-LUKS2
root=LUKS2+LVM+ext4
secure_boot=NOT_IMPLEMENTED
boot_verification=NOT_PERFORMED
status=UNBOOTED_EXPERIMENTAL_IMAGE
EOF
sha256sum "$IMAGE_PATH" > "$IMAGE_PATH.sha256"
printf 'Created %s\nUNBOOTED EXPERIMENTAL IMAGE: boot has not been verified.\n' "$IMAGE_PATH"
