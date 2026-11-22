{ config, pkgs, ... }:
let
  runnerDirectory = "/home/vale/dotfiles/services/forgejo/runner";
  runnerBuildDirectory = "/mnt/ssd/forgejo-runner-build";
in
{
  networking.firewall.allowedTCPPorts = [
    2222 # Forgejo SSH
  ];

  # Podman DNATs host port 2222 to Forgejo's container address.  Strict
  # reverse-path filtering can drop packets after that translation; loose
  # mode retains source-route validation while permitting the forwarded flow.
  networking.firewall.checkReversePath = "loose";

  sops.secrets.database_password_forgejo = {
    key = "database_password";
    sopsFile = ../../secrets/services/forgejo.yaml;
  };

  # Add this key with `sops secrets/services/forgejo.yaml` before activating:
  # runner_token: <token generated in Forgejo's runner settings>
  sops.secrets.forgejo_runner_token = {
    key = "runner_token";
    sopsFile = ../../secrets/services/forgejo.yaml;
    owner = "vale";
    group = "users";
    mode = "0400";
  };

  sops.templates.forgejo_environment = {
    path = "${config.services.rootlessCompose.secretsDir}/forgejo_environment";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
    FORGEJO__database__PASSWD=${config.sops.placeholder.database_password_forgejo}
    POSTGRES_PASSWORD=${config.sops.placeholder.database_password_forgejo}
    '';
  };

  # The release workflow uses the rpi4:host label and invokes Podman directly,
  # so the runner must use Vale's rootless Podman environment rather than the
  # separate podman-services account used for Compose stacks.
  users.users.vale.linger = true;
  systemd.tmpfiles.rules = [
    "d ${runnerBuildDirectory} 0700 vale users -"
  ];

  systemd.user.services.forgejo-runner = {
    description = "Forgejo Actions runner";
    unitConfig = {
      ConditionUser = "vale";
      RequiresMountsFor = [ runnerDirectory "/mnt/ssd" ];
    };
    wantedBy = [ "default.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = with pkgs; [
      forgejo-runner
      bash
      coreutils
      git
      gnumake
      nodejs
      podman
    ];
    environment = {
      TMPDIR = runnerBuildDirectory;
      TMP = runnerBuildDirectory;
      TEMP = runnerBuildDirectory;
    };
    serviceConfig = {
      WorkingDirectory = runnerDirectory;
      LoadCredential = [
        "runner_token:${config.sops.secrets.forgejo_runner_token.path}"
      ];
      ExecStartPre = pkgs.writeShellScript "forgejo-runner-register" ''
        set -eu

        # Registration persists in runner/.runner. Keep it host-local so the
        # token is only needed for initial registration or deliberate renewal.
        if [ -s ${runnerDirectory}/.runner ]; then
          exit 0
        fi

        token="$(cat "$CREDENTIALS_DIRECTORY/runner_token")"
        test -n "$token"

        ${pkgs.forgejo-runner}/bin/forgejo-runner register \
          --config ${runnerDirectory}/config.yaml \
          --no-interactive \
          --instance https://git.genei180.de/ \
          --token "$token" \
          --name nixos-master-rpi4 \
          --labels rpi4:host
      '';
      ExecStart = "${pkgs.forgejo-runner}/bin/forgejo-runner daemon --config ${runnerDirectory}/config.yaml";
      Restart = "always";
      RestartSec = "5s";
    };
  };
}