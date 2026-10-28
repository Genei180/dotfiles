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

- **Hosts** — machine-specific NixOS configurations in `hosts/`.
- **User environment** — shared and user-specific Home Manager configuration in
  `homeManager/`.
- **Reusable configuration** — NixOS modules shared between machines in
  `modules/`.
- **Services** — self-hosted service definitions and Compose-related files in
  `services/`.
- **Secrets** — credentials and private configuration encrypted with SOPS and
  Age in `secrets/`.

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

This is a central configuration repository rather than a collection of manually
copied files. Nix Flakes describe the available machines, NixOS configures each
host, and Home Manager configures the user environment. Shared settings live in
modules and are imported where needed; machine-specific settings stay with the
relevant host.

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

Secrets are encrypted with [SOPS](https://github.com/getsops/sops) and an Age
recipient configured in `.sops.yaml`. Encrypted files are
safe to commit; never commit a decrypted copy, a `.env` file, or terminal output
that contains a secret.

### Layout and ownership

Each encrypted file has comments naming its consumer. Key names are short within
their scope because the filename provides the context.

| File | Contents | Consumers |
| --- | --- | --- |
| `secrets/users.yaml` | Local NixOS login passwords | `modules/default-users.nix`, `hosts/tvos/configuration.nix` |
| `secrets/network.yaml` | Wi-Fi PSKs | `hosts/tvos/configuration.nix` |
| `secrets/ssh.yaml` | SSH authorized public keys | `modules/default-users.nix` |
| `secrets/wallhaven.yaml` | Wallhaven API key | `homeManager/users/Vale/home.nix` |
| `secrets/services/blog.yaml` | Blog SMTP configuration | Blog Compose stack |
| `secrets/services/home-assistant.yaml` | Zigbee2MQTT MQTT password | `services/home-assistant/home-assistant.nix` |
| `secrets/services/{forgejo,immich,mealie}.yaml` | Service database passwords | Corresponding service `<service>.nix` module |
| `secrets/services/nextcloud.yaml` | Nextcloud database and Collabora passwords | `services/nextcloud/nextcloud.nix` |
| `secrets/services/{pihole,minecraft,vaultwarden}.yaml` | Pi-hole web password, Minecraft RCON password, Vaultwarden admin token | Corresponding service `<service>.nix` module |
| `secrets/services/traefik.yaml` | Authelia JWT, session, and storage-encryption keys | `services/traefik/traefik.nix` |

`modules/sops.nix` provides only shared Age/SOPS setup. Service secret
declarations live beside their Compose manifests as `services/<service>/<service>.nix`.
Service-specific NixOS settings, such as Services's firewall port, live beside
the same manifest in `services/<service>/configuration.nix`. Encrypted service
values remain under `secrets/services/`; this keeps the encrypted data separate
while the NixOS declaration stays with its consumer. Compose files consume
rendered runtime files below `/run/podman-compose-secrets/` through `env_file`
or a read-only bind mount; plaintext credentials are not stored in Compose
files. These rendered files are owned by `podman-services` with mode `0400`.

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

SOPS prevents secrets from being committed
to the public repository and limits normal runtime access to `podman-services`,
but it cannot hide local secrets from a user who can become root.

### Reading and editing secrets

The configured Age identity is normally at
`~/.config/sops/age/keys.txt`. Read an encrypted file without changing it:

```bash
sops --decrypt secrets/users.yaml
sops --decrypt secrets/services/minecraft.yaml
```

Edit a file in an editor; SOPS decrypts it temporarily and re-encrypts it when
the editor exits:

```bash
sops secrets/users.yaml
sops secrets/services/nextcloud.yaml
```

Do **not** use shell redirection such as `sops --decrypt ... > file.yaml` in the
repository. It creates a plaintext file that can accidentally be committed.

### Local account passwords

`root_password`, `nixos_password`, and `tvos_root_password` are intentionally
stored as **plaintext inside the
encrypted** `secrets/users.yaml` file so they are readable after decryption.
Their matching `*_password_hash` values are what NixOS uses through normal
`hashedPasswordFile` declarations. Neither value enters the Nix store.

The current values were generated during the SOPS
with:

```bash
mkpasswd --method=sha-512
```

Enter the same chosen password at the prompt, then replace the corresponding
`*_password_hash` value in `users.yaml`. Rebuild the appropriate host. 

### Rotating service credentials

Changing a database password only in SOPS will break an initialized service.
For Forgejo, Mealie, Nextcloud, and other stateful services, first change the
credential in the database/application, then update the matching SOPS value,
then recreate/restart the Compose stack. Comments in each service file identify
legacy values that were retained while recovering the corrupted aggregate file.

### Adding a new secret

1. Put it in the narrowest matching file under `secrets/`, or create a new
   commented `secrets/services/<service>.yaml` file.
2. Encrypt a new file with SOPS:

   ```bash
   sops secrets/services/example.yaml
   ```

3. Declare a corresponding Module for Nix to use.

### Adding or replacing an Age recipient

Add the recipient to `.sops.yaml`, then re-encrypt every
secret file with the updated recipient set:

```bash
find secrets -type f -name '*.yaml' -print0 | xargs -0 -n1 sops updatekeys
```

Do not remove the current recipient until the new user/machine can decrypt a
test file. Each deployed NixOS host also needs its configured private identity
available through `/etc/ssh/SOPS_SSH_SECRET` before it can activate secrets.
