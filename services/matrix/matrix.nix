{ config, ... }:
let
  serviceUser = config.services.rootlessCompose.user;
  secretsDir = config.services.rootlessCompose.secretsDir;
in
{
  # Secrets are rendered only at activation time. They are bind-mounted read-only
  # into the containers and never become part of the Nix store.
  sops.secrets.matrix_initial_registration_token = {
    key = "initial_registration_token";
    sopsFile = ../../secrets/services/matrix.yaml;
  };

  sops.secrets.matrix_appservice_as_token = {
    key = "appservice_as_token";
    sopsFile = ../../secrets/services/matrix.yaml;
  };

  sops.secrets.matrix_appservice_hs_token = {
    key = "appservice_hs_token";
    sopsFile = ../../secrets/services/matrix.yaml;
  };

  sops.templates.continuwuity_config = {
    path = "${secretsDir}/continuwuity.toml";
    owner = serviceUser;
    mode = "0400";
    content = ''
      [global]
      # This name is permanent once the database has been initialized.
      server_name = "genei180.de"
      address = "0.0.0.0"
      port = 8008
      database_path = "/var/lib/continuwuity"

      # Registration remains token-gated. The first registered account becomes
      # the admin; disable registration after that initial account is created.
      allow_registration = false
      registration_token = "${config.sops.placeholder.matrix_initial_registration_token}"

      [global.well_known]
      client = "https://matrix.genei180.de"
      server = "matrix.genei180.de:443"
    '';
  };

  sops.templates.mautrix_whatsapp_config = {
    path = "${secretsDir}/mautrix-whatsapp-config.yaml";
    owner = serviceUser;
    mode = "0400";
    content = ''
      network:
        os_name: Mautrix-WhatsApp bridge
        browser_name: unknown
        initial_auto_reconnect: true
        enable_status_broadcast: false
        disable_status_broadcast_send: true
        url_previews: false
        history_sync:
          # Keep first pairing lightweight on the Raspberry Pi. Other chats are
          # created when new messages arrive.
          max_initial_conversations: 10
          request_full_sync: false
          media_requests:
            auto_request_media: false

      bridge:
        command_prefix: "!wa"
        personal_filtering_spaces: true
        private_chat_portal_meta: true
        bridge_status_notices: errors
        permissions:
          "@vale:genei180.de": admin

      database:
        type: sqlite3-fk-wal
        uri: file:/data/mautrix-whatsapp.db?_txlock=immediate
        max_open_conns: 1
        max_idle_conns: 1

      homeserver:
        address: http://continuwuity:8008
        domain: genei180.de
        software: standard
        websocket: false

      appservice:
        address: http://mautrix-whatsapp:29318
        hostname: 0.0.0.0
        port: 29318
        id: mautrix-whatsapp
        bot:
          username: whatsappbot
          displayname: WhatsApp bridge bot
        ephemeral_events: true
        as_token: "${config.sops.placeholder.matrix_appservice_as_token}"
        hs_token: "${config.sops.placeholder.matrix_appservice_hs_token}"
        username_template: whatsapp_{{.}}

      matrix:
        delivery_receipts: false
        message_error_notices: true
        sync_direct_chat_list: true
        # WhatsApp portals are private to the authorized local user(s).
        federate_rooms: false

      encryption:
        # Standard /sync encryption works with Continuwuity. Do not enable the
        # experimental appservice encryption path, which needs server support
        # documented only for recent Synapse versions.
        allow: true
        default: true
        require: false
        appservice: false
        self_sign: true
        allow_key_sharing: true
        pickle_key: generate

      logging:
        min_level: info
        writers:
          - type: stdout
            format: pretty-colored
    '';
  };

  systemd.tmpfiles.rules = [
    "d /mnt/disk/matrix 0750 ${serviceUser} users -"
    "d /mnt/disk/matrix/continuwuity 0700 ${serviceUser} users -"
    "d /mnt/disk/matrix/mautrix-whatsapp 0700 ${serviceUser} users -"
  ];

  # systemd-tmpfiles normally creates these at boot. Create them during
  # activation as well, because rootless Podman bind-mounts them immediately
  # when the Compose user unit starts on a first deployment.
  system.activationScripts.matrixStateDirectories = {
    deps = [ "specialfs" ];
    text = ''
      install -d -m 0750 -o ${serviceUser} -g users /mnt/disk/matrix
      install -d -m 0700 -o ${serviceUser} -g users /mnt/disk/matrix/continuwuity
      install -d -m 0700 -o ${serviceUser} -g users /mnt/disk/matrix/mautrix-whatsapp
    '';
  };
}
