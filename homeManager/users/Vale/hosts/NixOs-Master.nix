{ pkgs, ... }:
let
  serviceUser = "podman-services";
  machineSystemctl = "${pkgs.systemd}/bin/systemctl --machine=${serviceUser}@ --user";
  machineJournalctl = "${pkgs.systemd}/bin/journalctl --machine=${serviceUser}@";
  serviceRoot = "/home/vale/dotfiles/services";
in
{
  imports = [
    ./../modules/shell.nix
  ];

  home.file.".bashrc.d/podman-services.sh".text = ''
    # Rootless Podman stacks on NixOs-Master run as ${serviceUser}.
    _podman_services_runtime_dir="/run/user/$(id -u ${serviceUser})"

    services-run() {
      if [[ $# -eq 0 ]]; then
        cat >&2 <<'EOF'
    Usage: services-run <command> [arguments...]

    Examples:
      services-run podman ps
      services-run podman-compose -f nextcloud/podman-compose.yaml up -d
      services-run podman-compose -f traefik/podman-compose.yaml logs --follow
      services-run bash
    EOF
        return 2
      fi

      sudo -u ${serviceUser} env XDG_RUNTIME_DIR="$_podman_services_runtime_dir" \
        ${pkgs.bash}/bin/bash -c 'cd "$1"; shift; exec "$@"' \
        bash "${serviceRoot}" "$@"
    }

    _services-all-run() {
      local unit="$1"
      shift

      echo "Following ${serviceUser}'s $unit output..."
      sudo ${machineJournalctl} --user-unit="$unit" --since=now --follow --no-pager &
      local journal_pid=$!

      # Subscribe before starting the one-shot unit so its first stack output
      # is included in the terminal stream.
      sleep 0.2
      sudo ${machineSystemctl} "$@" "$unit"
      local status=$?

      kill "$journal_pid" 2>/dev/null || true
      wait "$journal_pid" 2>/dev/null || true
      return "$status"
    }

    services-all-status() {
      sudo ${machineSystemctl} status podman-compose-stacks.service "$@"
    }

    services-all-up() {
      _services-all-run podman-compose-stacks.service restart
    }

    services-all-down() {
      _services-all-run podman-compose-stacks-stop.service start
    }

    services-all-update() {
      _services-all-run podman-compose-auto-update.service start
    }
  '';
}
