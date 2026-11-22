{ lib, pkgs, nixos-raspberrypi, ... }:

let
  tvosLauncherIcons = pkgs.runCommand "tvos-launcher-icons" { } ''
    install -Dm644 ${pkgs.writeText "tvos-youtube.svg" ''
      <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 180">
        <rect width="256" height="180" rx="38" fill="#ff0033"/>
        <path d="M104 52v76l66-38z" fill="white"/>
      </svg>
    ''} "$out/share/icons/hicolor/scalable/apps/tvos-youtube.svg"
    install -Dm644 ${pkgs.writeText "tvos-prime-video.svg" ''
      <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 180">
        <rect width="256" height="180" rx="38" fill="#00a8e1"/>
        <path d="M50 58h42c26 0 42 13 42 34 0 15-8 26-22 31l30 41H99L74 128H62v36H22V58zm40 39c4 0 7-3 7-8 0-6-3-9-9-9H62v17h28z" fill="white"/>
        <path d="M126 145c28 19 64 20 94 2" fill="none" stroke="white" stroke-width="8" stroke-linecap="round"/>
        <path d="M205 137l17 10-15 12" fill="white"/>
      </svg>
    ''} "$out/share/icons/hicolor/scalable/apps/tvos-prime-video.svg"
  '';

  tvosKiosk = pkgs.writeShellApplication {
    name = "tvos-kiosk";
    runtimeInputs = with pkgs; [ coreutils procps ];
    text = ''
      set -euo pipefail

      url="''${1:?usage: tvos-kiosk URL}"
      profile_root="$HOME/.mozilla/firefox"

      # Preserve Firefox's normal profile, including cookies and authenticated
      # streaming accounts, while disabling session restoration for kiosk use.
      if [ -d "$profile_root" ]; then
        find "$profile_root" -mindepth 1 -maxdepth 1 -type d -name '*.default*' -print |
          while IFS= read -r profile; do
            printf '%s\n' \
              'user_pref("browser.startup.page", 1);' \
              'user_pref("browser.sessionstore.resume_from_crash", false);' \
              'user_pref("browser.sessionstore.max_resumed_crashes", 0);' \
              >> "$profile/user.js"
          done
      fi

      # --new-window forwards requests to an existing Firefox instance, which
      # can expose old windows/tabs. Shut it down cleanly, then start one kiosk
      # window using the same profile.
      pkill -TERM -u "$(id -u)" -x firefox 2>/dev/null || true
      for _ in $(seq 1 40); do
        pgrep -u "$(id -u)" -x firefox >/dev/null || break
        sleep 0.25
      done

      exec ${pkgs.firefox}/bin/firefox --kiosk "$url"
    '';
  };

in
{
  imports = with nixos-raspberrypi.nixosModules; [
    raspberry-pi-5.base
    raspberry-pi-5.display-vc4

    ./../../modules/sops.nix
    ./../../modules/default-users.nix
    ./../../modules/ssh-access.nix
    ./../../modules/home-network.nix
    ./../../modules/locales.nix
    # ./../../modules/auto-maintainance.nix
  ];

  networking.hostName = "tvos";
  networking.networkmanager.enable = true;

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "root" "vale" ];
  };

  nixpkgs.overlays = [
    (_final: prev: {
      kdePackages = prev.kdePackages // {
        plasma-bigscreen = prev.kdePackages.callPackage ./plasma-bigscreen.nix { };
      };
    })
  ];

  users.users.vale = {
    extraGroups = [ "video" "audio" "input" ];
  };

  # The Pi's VC4 HDMI driver already creates /dev/cec0 and /dev/cec1. Keep the
  # common CEC core available from boot and install userspace tools for adapter
  # discovery/control. `vale` can access these devices through the video group.
  boot.kernelModules = [ "cec" ];

  security.polkit.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    audio.enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  services.desktopManager.plasma6 = {
    enable = true;
    enableQt5Integration = false;
  };
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };
  services.displayManager = {
    sessionPackages = [ pkgs.kdePackages.plasma-bigscreen ];
    defaultSession = "plasma-bigscreen-wayland";
    autoLogin = {
      enable = true;
      user = "vale";
    };
  };

  environment.systemPackages = with pkgs; [
    alacritty
    firefox
    spotify-qt
    kdePackages.kdeconnect-kde
    kdePackages.plasma-systemmonitor
    kdePackages.systemsettings
    v4l-utils
    libcec
    tvosLauncherIcons

    # Bigscreen starts before a Home Manager user activation can reliably
    # refresh KDE's application database. Keep TV launcher entries system-wide.
    (makeDesktopItem {
      name = "tvos-settings";
      desktopName = "Settings";
      comment = "Configure this TV";
      exec = "${kdePackages.systemsettings}/bin/systemsettings";
      icon = "preferences-system";
      categories = [ "Settings" ];
    })
    (makeDesktopItem {
      name = "tvos-system-monitor";
      desktopName = "System Monitor";
      comment = "View system resource usage";
      exec = "${kdePackages.plasma-systemmonitor}/bin/plasma-systemmonitor";
      icon = "utilities-system-monitor";
      categories = [ "System" ];
    })
    (makeDesktopItem {
      name = "tvos-kde-connect";
      desktopName = "KDE Connect";
      comment = "Connect and manage devices";
      exec = "${kdePackages.kdeconnect-kde}/bin/kdeconnect-app";
      icon = "kdeconnect";
      categories = [ "Network" ];
    })
    (makeDesktopItem {
      name = "tvos-firefox";
      desktopName = "Firefox";
      comment = "Browse the web";
      exec = "${firefox}/bin/firefox --fullscreen";
      icon = "firefox";
      categories = [ "Network" "WebBrowser" ];
    })
    (makeDesktopItem {
      name = "tvos-spotify-connect";
      desktopName = "Spotify";
      comment = "Listen to music with the native Spotify client";
      exec = "${spotify-qt}/bin/spotify-qt";
      icon = "spotify-qt";
      categories = [ "Audio" "AudioVideo" ];
    })
    (makeDesktopItem {
      name = "tvos-youtube";
      desktopName = "YouTube";
      comment = "Watch YouTube in a clean kiosk window";
      exec = "${tvosKiosk}/bin/tvos-kiosk https://www.youtube.com/";
      icon = "tvos-youtube";
      categories = [ "AudioVideo" ];
    })
    (makeDesktopItem {
      name = "tvos-prime-video";
      desktopName = "Prime Video";
      comment = "Watch Amazon Prime Video in a clean kiosk window";
      exec = "${tvosKiosk}/bin/tvos-kiosk https://www.primevideo.com/";
      icon = "tvos-prime-video";
      categories = [ "AudioVideo" ];
    })
  ];

  # Plasma's wallpaper chooser scans this standard XDG data location. Keep the
  # actual image collection mutable in Pictures and expose it without copying.
  systemd.tmpfiles.rules = [
    "d /home/vale/.local/share/wallpapers 0755 vale users -"
  ];

  # The image wallpaper backend discovers KPackage-style wallpapers under
  # share/wallpapers. Keep one lightweight package per mutable source image;
  # the package assets are symlinks, so the collection is neither copied into
  # the Nix store nor duplicated on disk.
  systemd.services.tvos-wallpaper-packages = {
    description = "Expose the mutable TV wallpaper collection as Plasma wallpaper packages";
    before = [ "display-manager.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -eu

      source_dir=/home/vale/Pictures/Wallpapers
      packages_dir=/home/vale/.local/share/wallpapers

      rm -rf "$packages_dir/Wallpapers" "$packages_dir/TVOS-Wallpapers"
      mkdir -p "$packages_dir/TVOS-Wallpapers"

      # Wallpaper filenames in this managed collection do not contain newlines.
      find "$source_dir" -type f \
        \( -iname '*.avif' -o -iname '*.bmp' -o -iname '*.gif' -o -iname '*.heic' -o -iname '*.heif' -o -iname '*.jpeg' -o -iname '*.jpg' -o -iname '*.png' -o -iname '*.tif' -o -iname '*.tiff' -o -iname '*.webp' \) \
        -print |
      while IFS= read -r image; do
        relative_path="''${image#"$source_dir"/}"
        package_id="$(printf '%s' "$relative_path" | ${pkgs.coreutils}/bin/sha256sum | ${pkgs.coreutils}/bin/cut -c1-16)"
        extension="''${image##*.}"
        package_dir="$packages_dir/TVOS-Wallpapers/$package_id"

        mkdir -p "$package_dir/contents/images"
        cat > "$package_dir/metadata.json" <<EOF
      {
        "KPlugin": {
          "Id": "tvos-$package_id",
          "Name": "''${relative_path##*/}",
          "License": "Proprietary"
        }
      }
      EOF
        ln -sfn "$image" "$package_dir/contents/images/3840x2160.$extension"
        ln -sfn "$image" "$package_dir/contents/images/1920x1080.$extension"
      done

      chown -R vale:users "$packages_dir/TVOS-Wallpapers"
      ${pkgs.util-linux}/bin/runuser -u vale -- ${pkgs.coreutils}/bin/env \
        HOME=/home/vale \
        XDG_DATA_HOME=/home/vale/.local/share \
        XDG_DATA_DIRS=/run/current-system/sw/share \
        ${pkgs.kdePackages.kservice}/bin/kbuildsycoca6 --noincremental
    '';
  };

  systemd.services.display-manager.requires = [ "tvos-wallpaper-packages.service" ];

  # The VC4 HDMI CEC adapter must claim a playback-device logical address
  # before a television routes its remote navigation keys to the Pi. The
  # driver's RC passthrough then exposes Up/Down/Left/Right/OK on input5.
  # VC4's cec subsystem creates /dev/cec0 but does not expose an active
  # systemd dev-cec0.device unit, so do not Requires=/After= that unit.
  systemd.services.tvos-cec-playback = {
    description = "Register TVOS as an HDMI CEC playback device";
    after = [ "systemd-udev-settle.service" ];
    wants = [ "systemd-udev-settle.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStartPre = "${pkgs.coreutils}/bin/test -c /dev/cec0";
      ExecStart = "${pkgs.v4l-utils}/bin/cec-ctl -d /dev/cec0 --playback --osd-name TVOS";
    };
  };

  # HyperHDR is intentionally run from Vale's graphical user session (see Home
  # Manager), not as a Bigscreen launcher, so its PipeWire/portal screen
  # capture can access the Plasma Wayland session. TCP 8090 serves its web UI;
  # TCP 19444 is its LAN-only JSON-RPC API, used by Home Assistant's Hyperion
  # integration. WLED control is outbound from HyperHDR.
  networking.firewall.allowedTCPPorts = [
    8090
    19444
  ];

  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    aurorae
    plasma-browser-integration
    plasma-workspace-wallpapers
    kwin-x11
    ark
    elisa
    gwenview
    okular
    qrca
    kate
    ktexteditor
    khelpcenter
    baloo-widgets
    spectacle
    ffmpegthumbs
    krdp
  ];

  fonts.enableDefaultPackages = lib.mkForce false;

  system.stateVersion = "26.05";
}
