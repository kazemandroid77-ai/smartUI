# Smart UI OS image build plan

## Target

Build a raw, x86_64 UEFI disk image for the SanDisk Cruzer Blade 64GB USB drive. Android/OTG is the deployment path: Android writes the finished raw image; it does not partition or install Debian itself.

## Image layout

The first image is intentionally smaller than the target USB capacity so first boot can safely grow the data partition.

1. GPT partition table.
2. EFI System Partition (FAT32, approximately 1 GiB), unencrypted.
3. Dedicated /boot partition (approximately 1.5 GiB), unencrypted.
4. Remaining image space: LUKS2 container with LVM and an encrypted root filesystem.
5. Swap uses zram; do not create a fixed swap partition.

The ESP and boot partition are necessarily outside ordinary root-volume encryption for standard UEFI boot. Do not describe this as every byte of the USB being encrypted.

## Boot security requirements

- Use Debian 13 (Trixie) amd64 signed shim, GRUB and kernel packages where applicable.
- Secure Boot is not considered complete merely because firmware Secure Boot is enabled or a kernel package is signed.
- The initramfs must be covered by a verified trust chain. The intended target is a signed Unified Kernel Image (UKI), with a documented key-enrollment and recovery procedure.
- Never store a Secure Boot private signing key in this repository or in the resulting USB image. Use protected CI secrets or an external signing service, and do not enable signing until key custody and enrollment are configured.
- Do not publish a release image until Secure Boot verification, encrypted-root boot, recovery, and hardware compatibility tests pass.

## Build and release stages

1. CI preflight: validate repository scripts and required tooling.
2. Image construction: create GPT/ESP/boot/LUKS2/LVM/root and install Debian Trixie amd64.
3. Boot integration: configure initramfs encrypted-root unlock and signed UKI chain.
4. First boot: relocate the backup GPT header and expand the data partition, LUKS container, PV/LV and filesystem in a strictly ordered, idempotent operation.
5. Verification: inspect partition table, LUKS metadata, filesystem, boot files, Secure Boot signatures and SHA-256.
6. Publish the raw .img and checksums only after all required checks pass.

## Safety

The build pipeline must never write to a physical USB device. It only creates a regular image file in the CI workspace. Flashing the USB is a separate, explicit user operation and erases the selected target.

## Current status

This repository setup is a build foundation, not a finished operating-system image. No bootable image is published until the above security and integration gates are implemented and tested.
