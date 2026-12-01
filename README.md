# Smart UI OS

Smart & Modern Operating System  
Owned and designed by Modern Outlook™.

## Project goal

A Debian 13 (Trixie) amd64 UEFI operating system deployed to a USB drive as a raw disk image. The target device is a SanDisk Cruzer Blade 64GB. Android with USB OTG is the intended flashing client; it writes the completed image and does not perform the Debian/LUKS installation.

## Security model

The intended layout uses an unencrypted EFI System Partition and /boot, with the remaining system storage protected by LUKS2 and LVM. Standard UEFI boot files cannot simply be placed inside the encrypted root volume. Secure Boot must cover the initramfs as well as the kernel; a signed UKI and a tested key-enrollment process are required before the image can be called Secure-Boot complete.

Signing private keys must never be committed to this repository or stored on the USB image.

## Build status

The repository currently contains the build plan and a GitHub Actions preflight workflow. It does **not** yet contain a bootable image. The image builder, signed UKI integration, first-boot storage expansion, and hardware/security test suite are still required.

See [docs/BUILD-PLAN.md](docs/BUILD-PLAN.md) for the architecture and release gates.

## CI

The `Smart UI OS build preflight` workflow validates shell scripts on pushes and pull requests to `main`. A successful preflight is not a successful OS build and does not produce a flashable artifact.
