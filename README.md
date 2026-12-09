# dotfiles

These are my personal NixOS dotfiles: the configuration I use for my machines,
user environment, self-hosted services, and encrypted secrets. I keep it all in
one place so I can rebuild or redeploy my setup without having to remember every
manual installation step.

Nix describes the desired system declaratively and Git keeps the history. That
makes the setup reproducible: the same pinned configuration can be rebuilt on a
fresh or compatible system. The configuration is split into smaller modules, so
shared pieces can be reused across hosts, exchanged, or copied and adapted for
another setup.

## A note on contributions

Feel free to look around, borrow ideas, open issues, or send pull requests—tips
and improvements are always appreciated. That said, this is first and foremost
my personal configuration, built around my own machines and workflow. I may not
merge a contribution even when it is good, simply because it does not fit what I
need here. If it helps you, I encourage you to fork it and make it your own.

## At a glance

This is a central configuration repository rather than a collection of manually
copied files. Nix Flakes describe the available machines, NixOS configures each
host, and Home Manager configures the user environment. Shared settings live in
modules and are imported where needed; machine-specific settings stay with the
relevant host.

### Repository Folder layout

- **Hosts** — machine-specific NixOS configurations in `hosts/`.
- **User environment** — shared and user-specific Home Manager configuration in
  `homeManager/`.
- **Reusable configuration** — NixOS modules shared between machines in
  `modules/`.
- **Services** — self-hosted service definitions and Compose-related files in
  `services/`.
- **Secrets** — credentials and private configuration encrypted with SOPS and
  Age in `secrets/`.

### Core tools

- **[Nix](https://nixos.org/download/)** is the functional package
  manager and language underlying this setup. It builds packages and system
  configurations from declared inputs, keeps generations for atomic upgrades
  and rollbacks, and stores build outputs separately in `/nix/store`.
- **[Nix Flakes](https://nixos.org/manual/nix/stable/command-ref/new-cli/nix3-flake.html)**
  define this repository's inputs and outputs. `flake.nix` declares the NixOS,
  Home Manager, and SOPS dependencies; `flake.lock` pins their exact revisions.
  This makes a rebuild reproducible and lets one repository expose multiple
  named machine configurations.
- **[Home Manager](https://nix-community.github.io/home-manager/)** manages the
  per-user layer declaratively: shell configuration, desktop settings,
  user-level packages, and files under a user's home directory. It is imported
  as a NixOS module here, so `nixos-rebuild switch` deploys the system and the
  configured user environment together instead of requiring a separate manual
  setup step.
- **[SOPS with sops-nix](https://github.com/Mic92/sops-nix)** keeps passwords,
  API keys, and service configuration in the same Git repository without
  putting plaintext secrets in Git or the Nix store. SOPS encrypts the files;
  sops-nix decrypts only the declared values during activation and writes them
  to access-controlled runtime paths. This complements Flakes and Home Manager:
  Flakes reproduce the public configuration, Home Manager reproduces user
  settings, and SOPS supplies the private values that must not be public.

## What are dotfiles?

Dotfiles are configuration files that personalize a system or application. The
name comes from traditional Unix configuration files whose names begin with a
dot, such as `.bashrc`, `.gitconfig`, and `.config/`. In practice, “dotfiles”
often also includes configuration that does not begin with a dot: editor
settings, shell tools, window-manager settings, system configuration, and
service definitions.

Keeping these files in version control makes a setup repeatable and easier to
maintain. Changes have history, can be reviewed before they are applied, and can
be reused when setting up a new machine or recovering an existing one.

## How this repository manages dotfiles

The usual workflow is:

1. Edit the configuration in this repository.
2. Review the change with Git.
3. Apply the configuration for the current hostname:

   ```bash
   make switch
   ```

   This runs `nixos-rebuild switch --flake .#<hostname>`, so the machine's
   hostname must match a configuration exported by `flake.nix`. A specific host
   can also be selected directly:

   ```bash
   sudo nixos-rebuild switch --flake .#dev
   ```

4. Commit working changes so the same configuration is available on another
   machine or after a reinstall.

This layout separates host configuration, user configuration, services, and
secrets while keeping them discoverable in one repository. It is useful for
reproducing a workstation or server, sharing common configuration across
machines, deploying consistent user settings, and safely tracking encrypted
service credentials alongside the configuration that consumes them.

## Secrets

Secrets are encrypted with [SOPS](https://github.com/getsops/sops), using the
Age recipient configured in `.sops.yaml`. Encrypted files are safe to commit;
plaintext secrets, `.env` files, and terminal output containing secrets are not.

### Layout and ownership

`modules/sops.nix` provides only shared Age/SOPS setup. Service secret
declarations live beside their Compose manifests as `services/<service>/<service>.nix`.
Encrypted service values remain under `secrets/services/`, while their NixOS
declarations stay with the service that consumes them. Compose files receive
rendered runtime files below `/run/podman-compose-secrets/` through `env_file`
or read-only bind mounts; plaintext credentials are not stored in Compose files.
These rendered files are owned by `podman-services` with mode `0400`.

### Daily SOPS workflow

The configured Age identity is normally at `~/.config/sops/age/keys.txt`.
Use SOPS directly to inspect or edit an encrypted file:

```bash
sops secrets/services/nextcloud.yaml  # Edit and re-encrypt on exit.
```

Add a secret to the narrowest appropriate file under `secrets/` and declare its
runtime use next to the consuming NixOS service. When changing a credential for
an already initialized database or application, change it in the application
first, then update SOPS and recreate the stack. SOPS protects repository and
normal runtime access, but it cannot hide local secrets from someone who can
become root.

## Why Podman Compose instead of Quadlets or NixOS OCI containers?

The service stacks use Docker Compose-compatible files and run through rootless
Podman as the dedicated `podman-services` account. This was the most natural
way for me to start self-hosting and kept the initial setup approachable during
my NixOS trial period: Compose is familiar, there are many preconfigured
upstream examples, and the same stack definitions would have made a transition away from
NixOS easier if needed.

I may migrate selected stacks later if tighter Nix/systemd integration
becomes more useful than retaining Compose compatibility.

### Rootless Compose ownership model

Compose stacks run as the dedicated `podman-services` account.

```bash
# Run an arbitrary command as podman-services from the services root.
services-run podman ps
services-run podman-compose -f nextcloud/podman-compose.yaml logs --follow
services-run podman-compose -f traefik/podman-compose.yaml up -d

# Manage every stack configured in services.rootlessCompose.managedStacks.
services-all-status
services-all-up
services-all-down
services-all-update
```
