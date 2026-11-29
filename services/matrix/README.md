# Matrix and WhatsApp bridge operations

This stack runs Continuwuity as `genei180.de` and exposes it at
`https://matrix.genei180.de`. The configuration deliberately uses Matrix
delegation so user IDs remain short (`@user:genei180.de`) while client and
federation traffic use Traefik on HTTPS port 443.

## DNS and firewall prerequisites

Before activation, create public DNS records for both names pointing to the
existing Traefik public address:

```text
genei180.de          A/AAAA -> Traefik public address
matrix.genei180.de   A/AAAA -> Traefik public address
```

The existing Traefik firewall opening for TCP/443 is sufficient. Do **not**
open TCP/8008, TCP/8448, or TCP/29318. The public Traefik router serves:

- `https://matrix.genei180.de/_matrix/...`
- `https://matrix.genei180.de/_continuwuity/...`
- `https://genei180.de/.well-known/matrix/client`
- `https://genei180.de/.well-known/matrix/server`

## Deployment

No activation was performed by this change. After reviewing the generated
encrypted `secrets/services/matrix.yaml`, build and activate on `NixOs-Master`:

```bash
cd /home/vale/dotfiles
sudo nixos-rebuild switch --flake .#NixOs-Master
```

Inspect the stack as its rootless service account:

```bash
services-run podman-compose -f matrix/podman-compose.yaml ps
services-run podman-compose -f matrix/podman-compose.yaml logs --follow continuwuity
services-run podman-compose -f matrix/podman-compose.yaml logs --follow mautrix-whatsapp
```

Confirm delegation and client/federation routing:

```bash
curl https://genei180.de/.well-known/matrix/client
curl https://genei180.de/.well-known/matrix/server
curl https://matrix.genei180.de/_matrix/client/versions
curl https://matrix.genei180.de/_matrix/federation/v1/version
```

## First Matrix administrator

`secrets/services/matrix.yaml` contains a generated **initial** registration
token. Retrieve it only on the host using SOPS, register through a Matrix client
using `https://matrix.genei180.de` as the homeserver, then make a backup copy of
the token outside Git if operational policy requires it. The first account
becomes the Continuwuity administrator.

Immediately after that first account is created, edit
`services/matrix/matrix.nix` to set `allow_registration = false`, then rebuild:

```bash
sudo nixos-rebuild switch --flake .#NixOs-Master
```

Create any future accounts only with temporary tokens issued through the
Continuwuity admin room (`!admin token`), not by re-enabling open registration.

## Register mautrix-whatsapp with Continuwuity

On first startup, Compose copies the SOPS-rendered template into the writable
`/mnt/disk/matrix/mautrix-whatsapp/config.yaml`. The bridge then generates
`/mnt/disk/matrix/mautrix-whatsapp/registration.yaml` and exits. This is
expected. **Do not edit the generated tokens**: they must match the SOPS-rendered
bridge config.

If the SOPS appservice tokens change later, stop the bridge and remove both the
persisted `config.yaml` and `registration.yaml` before regenerating and
re-registering it. This deliberately preserves the bridge-generated encryption
pickle key during ordinary restarts.

1. Read the generated registration file as root locally (it contains the
   appservice tokens and must not be committed or pasted into chat systems).
2. From the first administrator account, open the automatically-created
   Continuwuity admin room and send the registration in a code block. The
   command is sent as a normal room message, not as a direct-message command
   to `@conduit`:

   ```yaml
   !admin appservices register

   <paste the complete contents of registration.yaml here>
   ```

   Confirm it with:

   ```text
   !admin appservices list-registered
   ```

3. Start/recreate the bridge container after registration:

   ```bash
   services-run podman-compose -f matrix/podman-compose.yaml up -d mautrix-whatsapp
   ```

`registration.yaml`, SQLite state, WhatsApp credentials, generated encryption
keys, and Continuwuity's RocksDB/media/signing material all live under
`/mnt/disk/matrix`, which already belongs to the existing HDD backup scope.

## Pair a WhatsApp account

Only `@vale:genei180.de` is granted bridge access (`admin`). Other Matrix users
have no bridge permission and cannot link accounts.

1. Start a direct chat with `@whatsappbot:genei180.de`.
2. Send `login qr` and scan the QR image in WhatsApp: **Settings / Menu → Linked
   devices → Link a device**.
3. Alternatively send `login phone`, then provide the phone number and enter the
   eight-character pairing code in WhatsApp using **Link with a phone number
   instead**.
4. Wait about a minute for portal rooms to appear. The configuration limits the
   first history sync to ten conversations and disables automatic historical
   media requests.

Do not pair an account automatically or through unattended scripts. WhatsApp
linked-device sessions can disconnect after extended phone inactivity.

## Security and maintenance notes

- No bridge port is exposed through Traefik or published on the host; only the
  private `matrix` Podman network reaches it.
- End-to-bridge encryption is enabled in standard `/sync` mode. The experimental
  appservice-encryption mode is deliberately disabled because its upstream
  documented homeserver prerequisites target recent Synapse releases, not
  Continuwuity.
- Container images and layers remain in the existing `/mnt/ssd/containers/storage`
  graph root. Durable state is strictly under `/mnt/disk/matrix`.
- The rootless Compose manager waits for `/mnt/disk`, `/mnt/ssd`, and the
  rendered SOPS configuration files before starting the stack, and Compose
  restarts both containers automatically.