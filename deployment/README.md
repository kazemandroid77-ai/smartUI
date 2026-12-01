# Experimental image deployment

The raw image targets x86_64 UEFI computers. Android is only the download and raw-flashing client over USB OTG; it does not build Debian or boot this PC operating system.

## Build

On a Debian/Ubuntu Linux host, install the packages used by the image workflow and run as root:

```bash
umask 077
printf '%s' 'your-passphrase' > /tmp/smartui-luks-passphrase
sudo env LUKS_PASSPHRASE_FILE=/tmp/smartui-luks-passphrase bash scripts/build-image.sh
```

Do not put the passphrase in shell history or commit the passphrase file. The experimental builder uses the supplied passphrase at build time. It does not yet implement first-boot enrollment or user provisioning.

## Status

Output is an **UNBOOTED EXPERIMENTAL IMAGE** until tested with UEFI firmware. Structural validation is not proof of boot. Secure Boot, first-boot expansion, QEMU/OVMF, and physical-device tests remain future work. Raw flashing erases the selected USB device; verify the target carefully.
