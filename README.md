# dotfiles

What are Dotfiles.

How i Manage and use them (Central Repo)

What this is for:
- Hosts
- Services (Transfearable Seperation)
- User Managment


- Secrets Managment

## Secrets / personal values

This repo is for personal use. Some values are intentionally specific to my own
machines and services, but the following items should be reviewed before making
the repo public, sharing it, or reusing it on a different setup.

### Should be moved to SOPS / replaced

- [ ] `modules/default-users.nix`
  - `hashedPassword` for `root` and `genei180`
- [ ] `hosts/NixOs-Node1/configuration.nix`
  - Commented K3s `token` before enabling the K3s agent
  - `hashedPassword` for `root` and `genei180`
- [ ] `hosts/tvos/configuration.nix`
  - WiFi network `psk`
- [ ] `services/home-assistant/zigbee2mqtt/configuration.yaml`
  - MQTT `password`
- [ ] `services/forgejo/podman-compose.yaml`
  - `FORGEJO__database__PASSWD`
  - `POSTGRES_PASSWORD`
- [ ] `services/mealie/podman-compose.yaml`
  - `POSTGRES_PASSWORD` for the Mealie app database connection
  - `POSTGRES_PASSWORD` for the Postgres container
- [ ] `services/nextcloud/podman-compose.yaml`
  - `MYSQL_PASSWORD`
  - Collabora `password`
- [ ] `services/pihole/podman-compose.yaml`
  - `FTLCONF_webserver_api_password`
- [ ] `services/traefik/authelia/config/configuration.yml`
  - `jwt_secret`
  - `session.secret`
  - `storage.encryption_key`
- [ ] `services/vaultwarden/podman-compose.yml`
  - `ADMIN_TOKEN`
- [ ] `.sops.yaml`
  - Replace the SOPS `age` recipient when another user or machine should be able
    to decrypt the secrets.

`secrets/secrets.yaml` is already SOPS-encrypted and was not treated as a
plaintext secret leak. It still needs to be re-encrypted when the SOPS recipient
changes.

### SSH public keys

Move the SSH Access into its own Module
(And move Public Keys into Sops File)


- Screenshots



Inspired by:
https://gitlab.com/Zaney/zaneyos/-/tree/main?ref_type=heads

Got me Started on Seperation
