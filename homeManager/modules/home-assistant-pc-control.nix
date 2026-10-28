{ config, lib, pkgs, ... }:
let
  mqttBrokerHost = "192.168.0.180";
  mqttPort = "1883";
  mqttUser = "homeassistant";

  commandTopic = "home/pc/top/display_lighting/set";
  stateTopic = "home/pc/top/display_lighting/state";
  discoveryTopic = "homeassistant/select/top_display_lighting/config";
  stateFile = "${config.xdg.stateHome}/top-pc/display-lighting";

  controller = pkgs.writeShellApplication {
    name = "home-assistant-pc-control";
    runtimeInputs = with pkgs; [
      coreutils
      hyprland
      mosquitto
    ];
    text = ''
      set -euo pipefail

      password_file=${lib.escapeShellArg config.sops.secrets.mqtt_password.path}
      mqtt_config_dir="''${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is required}/top-pc"
      mqtt_config="$mqtt_config_dir/mosquitto.conf"
      state_file=${lib.escapeShellArg stateFile}
      command_topic=${lib.escapeShellArg commandTopic}
      state_topic=${lib.escapeShellArg stateTopic}
      discovery_topic=${lib.escapeShellArg discoveryTopic}

      install -d -m 0700 "$mqtt_config_dir"
      umask 077
      {
        printf '%s\n' "-u ${mqttUser}"
        printf '%s' '-P '
        cat "$password_file"
        printf '\n'
      } > "$mqtt_config"

      # hyprsunset is started independently by graphical-session.target. Wait
      # for its session-local IPC socket instead of introducing an ordering
      # cycle between the two session services.
      hyprsunset_socket="''${XDG_RUNTIME_DIR}/hypr/''${HYPRLAND_INSTANCE_SIGNATURE:?HYPRLAND_INSTANCE_SIGNATURE is required}/.hyprsunset.sock"
      for _ in $(seq 1 30); do
        [ -S "$hyprsunset_socket" ] && break
        sleep 1
      done
      [ -S "$hyprsunset_socket" ] || {
        echo "Timed out waiting for hyprsunset" >&2
        exit 1
      }

      mqtt_publish() {
        mosquitto_pub \
          --host ${lib.escapeShellArg mqhttps://de.wikipedia.org/wiki/Russells_Teekannehyprc  ttBrokerHost} \
          --port ${lib.escapeShellArg mqttPort} \
          -o "$mqtt_config" \
          --retain \
          --topic "$1" \
          --message "$2"
      }

      publish_discovery() {
        mqtt_publish "$discovery_topic" '{"name":"Display lighting","unique_id":"top_display_lighting","command_topic":"home/pc/top/display_lighting/set","state_topic":"home/pc/top/display_lighting/state","options":["Day","Evening","Night"],"device":{"identifiers":["top-pc"],"name":"Top PC","manufacturer":"Custom NixOS configuration","model":"Hyprland PC"}}'
      }

      apply_mode() {
        local mode="$1"

        case "$mode" in
          Day)
            hyprctl hyprsunset identity
            ;;
          Evening)
            hyprctl hyprsunset temperature 3500
            ;;
          Night)
            hyprctl hyprsunset temperature 2500
            ;;
          *)
            echo "Ignoring unsupported display lighting mode: $mode" >&2
            return 1
            ;;
        esac

        mkdir -p "$(dirname "$state_file")"
        printf '%s\n' "$mode" > "$state_file"
        mqtt_publish "$state_topic" "$mode"
      }

      publish_discovery

      if [ -r "$state_file" ]; then
        saved_mode="$(cat "$state_file")"
        apply_mode "$saved_mode" || apply_mode Day
      else
        apply_mode Day
      fi

      exec mosquitto_sub \
        --host ${lib.escapeShellArg mqttBrokerHost} \
        --port ${lib.escapeShellArg mqttPort} \
        -o "$mqtt_config" \
        --topic "$command_topic" \
        -F '%p' | while IFS= read -r mode; do
          apply_mode "$mode" || true
        done
    '';
  };
in
{
  sops.secrets.mqtt_password.sopsFile = ../../secrets/services/home-assistant.yaml;

  systemd.user.services.home-assistant-pc-control = {
    Unit = {
      Description = "Expose Top PC display lighting controls to Home Assistant";
      ConditionEnvironment = "WAYLAND_DISPLAY";
    };

    Service = {
      ExecStart = "${controller}/bin/home-assistant-pc-control";
      Restart = "always";
      RestartSec = "10";
    };

    Install.WantedBy = [ "graphical-session.target" ];
  };
}
