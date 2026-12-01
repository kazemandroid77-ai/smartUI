# Smart UI OS

Smart & Modern Operating System  
Owned and designed by Modern Outlook™.

## Project goal

A Debian 13 (Trixie) amd64 UEFI operating system deployed to a USB drive as a raw disk image. The target device is a SanDisk Cruzer Blade 64GB. Android with USB OTG is the intended flashing client; it writes the completed image and does not perform the Debian/LUKS installation.

## Security model

The intended layout uses an unencrypted EFI System Partition and /boot, with the remaining system storage protected by LUKS2 and LVM. Standard UEFI boot files cannot simply be placed inside the encrypted root volume. Secure Boot must cover the initramfs as well as the kernel; a signed UKI and a tested key-enrollment process are required before the image can be called Secure-Boot complete.

Signing private keys must never be committed to this repository or stored on the USB image.

## Build status

An experimental image-builder implementation is available on the `feature/real-image-builder` branch. It creates a raw GPT image with an unencrypted ESP and `/boot`, plus LUKS2/LVM/ext4 root storage. The image has not yet been built and boot-tested. First-boot enrollment and expansion, user provisioning, Secure Boot, QEMU/OVMF, and physical-hardware verification remain outstanding.

See [docs/BUILD-PLAN.md](docs/BUILD-PLAN.md) for the architecture and release gates.

## CI

The `Smart UI OS build preflight` workflow validates the repository foundation. The experimental image workflow is separate and requires the `LUKS_PASSPHRASE` Actions secret. A successful preflight is not a successful OS build; image artifacts remain explicitly unbooted until firmware testing succeeds.
