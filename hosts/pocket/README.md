# Pocket (OnePlus 6)

`pocket` is this repository's NixOS configuration for a OnePlus 6 phone. It
combines an experimental Plasma Mobile session and phone-specific settings with
shared locale and SSH modules from this repository.

## Mobile NixOS dependency

[Mobile NixOS](https://mobile.nixos.org/) extends NixOS with the boot and
device-specific configuration needed for supported mobile hardware. `pocket`
imports its OnePlus 6 (`oneplus-enchilada`) device configuration directly via
the flake input; its hardware tree is not copied into this repo.
Pocket uses Mobile NixOS's development revision and a separate NixOS unstable
Nixpkgs input. Both are recorded in the root flake lock. This can be newer than
Mobile NixOS's known-good pin, so updates require build and device testing.
Pocket reuses the repository's shared sops-nix input.
Its device kernel is provided by Mobile NixOS and may be older than userspace.
Pocket uses the shared Home Manager release from Top with unstable Nixpkgs;
Home Manager warns that their release versions differ. The setup must be
build-tested after updates.

The host disables `mobile.boot.boot-control` as in the original bootstrap
configuration, avoiding the Ruby/Perl cross-compilation issues it noted. This
setting applies to every Pocket build, not only initial images.

The host-specific system assembly lives in `default.nix` alongside the host
configuration. Flake inputs remain in the root flake because Nix resolves and
locks those dependencies there.

## Existing installation

The phone's working repository snapshot is `/home/vale/dotfiles`. Synchronize
changes from the local checkout before rebuilding; it is not a Git checkout.
Pocket reuses Top's shell and Nextcloud configuration, printing and Podman,
while using Plasma Mobile with SDDM instead of Top's Hyprland desktop. Top's
automatic upgrades and garbage collection are intentionally not enabled here.
The GNOME/GDM settings are commented out for an easy rollback. Plasma Mobile
has not yet been tested on this phone; touchscreen login, on-screen keyboard,
and device integration may require additional configuration.

**Do not switch or reboot yet.** The previous switch reported that NixOS
does not know how to make the configuration bootable; boot persistence has
not been verified. Investigate this warning and retain recovery access first.
Once bootability is understood and a build has succeeded, the rebuild command
from the repository root is:

```bash
sudo nixos-rebuild switch --flake .#pocket
```

The host uses NetworkManager and the shared user, SOPS and SSH modules. They
create the `vale` account, provision the root password hash and authorized SSH
keys from encrypted secrets, and disable SSH password authentication and root
password login. Before switching, provision `/etc/ssh/SOPS_SSH_SECRET` with an
SSH private key able to decrypt the repository's SOPS secrets. Without it,
secret provisioning and the SSH service can fail; retain a working local or
recovery login. The shared user module sets an initial password for `vale`;
change it immediately on a new installation.

The original bootstrap passwords, Wi-Fi credentials and static Ethernet address
are not included. Configure Wi-Fi separately through NetworkManager.

## Building an initial image

First-time image creation and flashing are separate from an on-device rebuild.
Start with the [Mobile NixOS getting started guide](https://mobile.nixos.org/getting-started.html)
and the [OnePlus 6 build and installation instructions](https://mobile.nixos.org/devices/oneplus-enchilada.html),
which describe how to build Fastboot images and prepare the device. Those upstream
instructions use the Mobile NixOS source tree and may refer to a newer revision;
this repository's `.#pocket` rebuild command does not itself produce a flashable
image, and an image-building workflow using this configuration has not been
verified here.

**Back up the device first.** Unlocking the bootloader and flashing partitions
can erase data; follow the device-specific instructions carefully.
