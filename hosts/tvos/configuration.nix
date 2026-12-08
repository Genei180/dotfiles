{ config, lib, pkgs, nixos-raspberrypi, inputs, ... }:

let
  tvosFirefox = config.programs.firefox.finalPackage;

  # Do not put the normal TV UI through the experimental rpi-hevc-dec/V4L2
  # Request API path. Its Broadcom SAND output produces black video on this Pi.
  # Moonlight's persisted `videodec=2` setting below selects FFmpeg software
  # HEVC decoding, so the unmodified upstream package is the reliable path.
  tvosMoonlightQt = pkgs.moonlight-qt;

  # Preserve the original Prime Video artwork unchanged. Frame its wide,
  # opaque native tile on a dark rounded canvas so it remains distinct from
  # the Bigscreen wallpaper without recoloring or redrawing the official icon.
  tvosPrimeVideoSource = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/homarr-labs/dashboard-icons/main/png/prime-video.png";
    hash = "sha256-pA0/mFpB9HgjTTRkqWrxZx8LT504YVTzzlNEWXUSH0o=";
  };

  tvosPrimeVideoIcon = pkgs.runCommand "tvos-prime-video-icon.png" {
    nativeBuildInputs = [ pkgs.imagemagick ];
  } ''
    magick -size 1024x1024 xc:'#151515' \
      \( ${tvosPrimeVideoSource} -alpha off -resize 900x900 \) \
      -gravity center \
      -compose over -composite \
      \( -size 1024x1024 xc:none -fill white -draw 'roundrectangle 0,0 1023,1023 120,120' \) \
      -alpha off -compose CopyOpacity -composite \
      "$out"
  '';

  tvosSteamBigPictureIcon = pkgs.runCommand "tvos-steam-big-picture-icon.png" {
    nativeBuildInputs = [ pkgs.imagemagick ];
  } ''
    magick -size 1024x1024 xc:'#151515' \
      \( ${pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/homarr-labs/dashboard-icons/main/png/steam.png";
        hash = "sha256-haRtaPRtXAGeceur2YugFkGNGP8iIpMs3zWi+M3fCOQ=";
      }} -alpha off -resize 900x900 \) \
      -gravity center \
      -compose over -composite \
      \( -size 1024x1024 xc:none -fill white -draw 'roundrectangle 0,0 1023,1023 120,120' \) \
      -alpha off -compose CopyOpacity -composite \
      "$out"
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

      exec ${tvosFirefox}/bin/firefox --kiosk "$url"
    '';
  };

  # Moonlight runs in Plasma Bigscreen's active Wayland session. Keep the
  # launcher deliberately small: decoder selection belongs to Moonlight's
  # persisted configuration, while the old Pi Request-API copyback switches
  # must not leak into a software-decoded stream.
  tvosMoonlight = pkgs.writeShellApplication {
    name = "tvos-moonlight";
    runtimeInputs = with pkgs; [ coreutils gnugrep gnused util-linux ];
    text = ''
      set -euo pipefail

      export QT_QPA_PLATFORM=wayland
      export SDL_VIDEODRIVER=wayland

      # Moonlight can persist its decoder selector as auto (0) after it exits,
      # which re-enables the broken Pi V4L2 Request API decoder on the next
      # launch. Enforce the known-good software choice at launch time, not only
      # during Home Manager activation. Keep all pairing and host fields intact.
      moonlight_config="''${XDG_CONFIG_HOME:-$HOME/.config}/Moonlight Game Streaming Project/Moonlight.conf"
      mkdir -p "$(dirname "$moonlight_config")"
      if [ -e "$moonlight_config" ]; then
        sed -i \
          -e '/^videocfg=/c\videocfg=2' \
          -e '/^videodec=/c\videodec=2' \
          -e '/^hdr=/c\hdr=false' \
          -e '/^yuv444=/c\yuv444=false' \
          "$moonlight_config"

        for setting in videocfg=2 videodec=2 hdr=false yuv444=false; do
          key="''${setting%%=*}"
          grep -q "^''${key}=" "$moonlight_config" || \
            sed -i "/^\[General\]$/a ''${setting}" "$moonlight_config"
        done
      else
        printf '%s\n' \
          '[General]' \
          'videocfg=2' \
          'videodec=2' \
          'hdr=false' \
          'yuv444=false' \
          > "$moonlight_config"
      fi

      log_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/moonlight"
      log_file="$log_dir/tvos-moonlight.log"
      mkdir -p "$log_dir"
      {
        printf '\n===== %s =====\n' "$(date --iso-8601=seconds)"
        printf 'command:'
        printf ' %q' "${tvosMoonlightQt}/bin/moonlight" "$@"
        printf '\nQT_QPA_PLATFORM=%s\nSDL_VIDEODRIVER=%s\n' \
          "$QT_QPA_PLATFORM" "$SDL_VIDEODRIVER"
      } >> "$log_file"

      exec ${tvosMoonlightQt}/bin/moonlight "$@" >> "$log_file" 2>&1
    '';
  };

in
{
  imports = with nixos-raspberrypi.nixosModules; [
    # Keep the matching 26.05 Raspberry Pi base/bootloader module with the
    # fallback vendor kernel. The upstream 26.11 bootloader module expects
    # kernel metadata unavailable on that known-good kernel package.
    ./../../modules/tvos/raspberry-pi-5-base.nix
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
  networking.interfaces.wld0.ipv4.addresses = [
    {
      address = "192.168.0.184";
      prefixLength = 24;
    }
  ];

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "root" "vale" ];
    # nixos-raspberrypi publishes its vendor kernel and matching firmware to
    # this cache. The first 26.11 build must still pass the same settings on
    # the command line because this system configuration is not active yet.
    extra-substituters = [
      "https://nixos-raspberrypi.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
    ];
  };

  # Decrypt the Moonlight pairing recovery snapshot as root. Home Manager runs
  # as Vale and must not be granted access to /etc/ssh/SOPS_SSH_SECRET; it only
  # reads this already-decrypted, Vale-owned copy when the mutable Moonlight
  # config is missing.
  sops.secrets.moonlight_pairing_config = {
    sopsFile = ./../../secrets/streaming/pairings.yaml;
    key = "moonlight_conf";
    owner = "vale";
    group = "users";
    mode = "0600";
  };

  # Plasma Bigscreen is provided natively by kdePackages on NixOS 26.11.
  nixpkgs.overlays = [
    inputs.nixos-aarch64-widevine.overlays.default
  ];

  users.users.vale = {
    extraGroups = [ "video" "audio" "input" ];
  };

  # Retain the normal VC4 KMS memory reservation for the desktop compositor.
  hardware.raspberry-pi.config.all.dt-overlays.vc4-kms-v3d.enable = false;
  hardware.raspberry-pi.extra-config = ''
    dtoverlay=vc4-kms-v3d,cma-256
  '';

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
  # Do not use services.spotifyd here: its NixOS module runs spotifyd as a
  # DynamicUser system service, while PipeWire's PulseAudio compatibility
  # server belongs to Vale's graphical session. The corresponding user service
  # is defined in homeManager/users/Vale/hosts/tvos.nix.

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

  # Bigscreen rewrites applications-blacklistrc during session startup, after
  # Home Manager has already activated. Generate the complete blacklist after
  # Home Manager and before SDDM, then make that one file immutable until the
  # next boot so Plasma cannot restore its short built-in blacklist.
  systemd.services.tvos-bigscreen-launcher-blacklist = {
    description = "Prepare the Plasma Bigscreen launcher blacklist";
    after = [ "home-manager-vale.service" ];
    before = [ "display-manager.service" ];
    wantedBy = [ "display-manager.service" ];
    path = with pkgs; [ coreutils e2fsprogs findutils gawk gnused ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -euo pipefail

      config=/home/vale/.config/plasma-bigscreen/applications-blacklistrc
      install -d -o vale -g users -m 0755 "$(dirname "$config")"
      chattr -i "$config" 2>/dev/null || true

      # KMenuEdit left a stale menu that explicitly retained cups.desktop and
      # constrained the launcher to that old menu. Bigscreen needs to rebuild
      # its application model from the standard desktop-entry directories.
      rm -f /home/vale/.config/menus/applications-kmenuedit.menu
      rm -f /home/vale/.cache/ksycoca6_*

      application_dirs=(/run/current-system/sw/share/applications)
      for directory in \
        /etc/profiles/per-user/vale/share/applications \
        /home/vale/.nix-profile/share/applications \
        /home/vale/.local/share/applications; do
        if [ -d "$directory" ]; then
          application_dirs+=("$directory")
        fi
      done

      blacklist="$({
        find -L "''${application_dirs[@]}" -maxdepth 1 -type f -name '*.desktop' -printf '%f\n'
        # cups.desktop is contributed by the old KMenuEdit menu rather than
        # one of the normal desktop-entry directories on this system.
        printf '%s\n' cups
      } | sort -u | sed 's/\.desktop$//' | awk '$0 != "firefox" && $0 != "VacuumTube" && $0 != "tvos-jellyfin" && $0 != "tvos-moonlight" && $0 != "tvos-steam-big-picture" && $0 != "tvos-kde-connect" && $0 != "tvos-prime-video" && $0 != "tvos-settings" && $0 != "tvos-system-monitor" { entries = entries (entries ? "," : "") $0 } END { print entries }')"

      printf '[Applications]\nblacklist=%s\n' "$blacklist" > "$config"
      chown vale:users "$config"
      chmod 0644 "$config"
      chattr +i "$config"
      rm -f /home/vale/.config/applications-blacklistrc

      # Plasma Bigscreen's launcher model consumes KDE's service cache. Build
      # it only after the complete blacklist and the system-wide TV launchers
      # are ready, otherwise the first graphical session can retain a cache
      # from before tvos-jellyfin.desktop existed.
      ${pkgs.util-linux}/bin/runuser -u vale -- ${pkgs.coreutils}/bin/env \
        HOME=/home/vale \
        XDG_CACHE_HOME=/home/vale/.cache \
        XDG_DATA_HOME=/home/vale/.local/share \
        XDG_DATA_DIRS=/run/current-system/sw/share:/etc/profiles/per-user/vale/share \
        ${pkgs.kdePackages.kservice}/bin/kbuildsycoca6 --noincremental
    '';
  };

  # Enable EME and allow Firefox to acquire Widevine through its normal GMP
  # mechanism. This is an ARM64 best-effort configuration: Firefox must still
  # offer a compatible Widevine CDM in about:addons for Prime Video to play.
  programs.firefox = {
    enable = true;
    package = pkgs.firefox;
    preferences = {
      "media.eme.enabled" = true;
      "browser.eme.ui.enabled" = true;
      "media.gmp-widevinecdm.enabled" = true;
    };
  };

  # Firefox on aarch64 Linux needs an externally supplied Widevine GMP. The
  # overlay above packages the ARM64 CDM and exposes Firefox's GMP directory.
  environment.sessionVariables.MOZ_GMP_PATH =
    "${pkgs.widevine-cdm-lacros}/gmp-widevinecdm/system-installed";

  environment.systemPackages = with pkgs; [
    alacritty
    tvosMoonlightQt
    jellyfin-desktop
    spotifyd
    vacuum-tube
    gnumake
    # The native Bigscreen Wayland launcher sources plasma-bigscreen-common-env
    # by name. SDDM's session package registration exposes the .desktop file,
    # but does not put that helper on PATH.
    kdePackages.plasma-bigscreen
    kdePackages.kdeconnect-kde
    kdePackages.plasma-systemmonitor
    kdePackages.systemsettings
    v4l-utils
    libcec
    # Bigscreen starts before a Home Manager user activation can reliably
    # refresh KDE's application database. Keep TV launcher entries system-wide.
    (makeDesktopItem {
      name = "tvos-jellyfin";
      desktopName = "Jellyfin";
      comment = "Watch media with the Jellyfin Desktop client";
      exec = "${jellyfin-desktop}/bin/jellyfin-desktop";
      # Match Jellyfin Desktop's own packaged hicolor icon. The generic
      # `jellyfin` name is not supplied by the package on TVOS.
      icon = "org.jellyfin.JellyfinDesktop";
      categories = [ "AudioVideo" "Network" ];
    })
    (makeDesktopItem {
      name = "tvos-moonlight";
      desktopName = "Moonlight";
      comment = "Connect to Sunshine hosts and select streamed applications";
      # UI mode takes no action-specific command-line options. Hardware decode
      # is selected persistently through Moonlight's videodec=1 setting.
      exec = "${tvosMoonlight}/bin/tvos-moonlight";
      icon = "moonlight";
      categories = [ "Game" "Network" ];
    })
    (makeDesktopItem {
      name = "tvos-steam-big-picture";
      desktopName = "Steam Big Picture";
      # rpi-hevc-dec currently returns zeroed luma through the V4L2 Request
      # API path. Software HEVC was verified at 1920x1080x60 and bypasses
      # that unstable decoder until the kernel/Request-API issue is fixed.
      comment = "Stream Steam Big Picture from Chongus Maximus (software HEVC decode)";
      # Moonlight 6.2 accepts --1080, not --resolution 1080; global options
      # must precede the stream subcommand.
      exec = "${tvosMoonlight}/bin/tvos-moonlight --1080 --fps 60 --video-codec HEVC --video-decoder software stream 192.168.0.182 \"Steam Big Picture\"";
      icon = tvosSteamBigPictureIcon;
      categories = [ "Game" "Network" ];
    })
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
      name = "tvos-prime-video";
      desktopName = "Prime Video";
      comment = "Watch Amazon Prime Video in a clean kiosk window";
      exec = "${tvosKiosk}/bin/tvos-kiosk https://www.primevideo.com/";
      icon = tvosPrimeVideoIcon;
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
    # Spotify Connect's control endpoint advertised by spotifyd via mDNS.
    57621
  ];
  networking.firewall.allowedUDPPorts = [
    # mDNS / Zeroconf discovery for Spotify Connect.
    5353
  ];

  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    aurorae
    plasma-browser-integration
    plasma-workspace-wallpapers
    akonadiconsole
    ark
    discover
    elisa
    gwenview
    kmail
    kontact
    merkuro
    okular
    print-manager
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
