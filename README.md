# dotfiles

What are Dotfiles.

How i Manage and use them (Central Repo)

What this is for:
- Hosts
- Services (Transfearable Seperation)
- User Managment


- Secrets Managment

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
| `secrets/services/{forgejo,mealie}.yaml` | Service database passwords | Corresponding service `<service>.nix` module |
| `secrets/services/nextcloud.yaml` | Nextcloud database and Collabora passwords | `services/nextcloud/nextcloud.nix` |
| `secrets/services/{pihole,minecraft,vaultwarden}.yaml` | Pi-hole web password, Minecraft RCON password, Vaultwarden admin token | Corresponding service `<service>.nix` module |
| `secrets/services/traefik.yaml` | Authelia JWT, session, and storage-encryption keys | `services/traefik/traefik.nix` |

`modules/sops.nix` provides only shared Age/SOPS setup. Service secret
declarations live beside their Compose manifests as `services/<service>/<service>.nix`.
Service-specific NixOS settings, such as Minecraft's firewall port, live beside
the same manifest in `services/<service>/configuration.nix`. Encrypted service
values remain under `secrets/services/`; this keeps the encrypted data separate
while the NixOS declaration stays with its consumer. Compose files consume
rendered runtime files below `/run/secrets/rendered/` through `env_file` or a
read-only bind mount; plaintext credentials are not stored in Compose files.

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


- Screenshots



Inspired by:
https://gitlab.com/Zaney/zaneyos/-/tree/main?ref_type=heads

Got me Started on Seperation
