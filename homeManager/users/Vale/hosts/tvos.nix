{ lib, pkgs, ... }:
let
  bigscreenConfig = pkgs.writeText "plasma-org.kde.plasma.bigscreen-appletsrc" ''
    [Containments][1]
    formfactor=0
    immutability=0
    lastScreen=0
    location=0
    plugin=org.kde.bigscreen.homescreen
    wallpaperplugin=org.kde.image

    [Containments][1][General]
    coloredTiles=false

    [Containments][1][Wallpaper][org.kde.image][General]
    Image=file:///home/vale/Pictures/Wallpapers/rene-aigner-blackkit.jpg
    SlidePaths=/home/vale/Pictures/Wallpapers/
  '';

  tvosHyperhdr = pkgs.writeShellApplication {
    name = "tvos-hyperhdr";
    runtimeInputs = with pkgs; [ coreutils systemd ];
    text = ''
      set -euo pipefail

      # The portal backend is activated after the Bigscreen shell. Wait for
      # ScreenCast itself rather than racing the portal's well-known name.
      for _ in $(seq 1 60); do
        if busctl --user introspect \
          org.freedesktop.portal.Desktop \
          /org/freedesktop/portal/desktop \
          org.freedesktop.portal.ScreenCast >/dev/null 2>&1; then
          exec ${pkgs.hyperhdr}/bin/hyperhdr \
            --service \
            --pipewire \
            --userdata "$HOME/.config/hyperhdr"
        fi
        sleep 1
      done

      echo "HyperHDR: ScreenCast portal did not become available within 60 seconds" >&2
      exit 1
    '';
  };

in
{
  home.username = "vale";
  home.homeDirectory = lib.mkForce "/home/vale";
  home.stateVersion = "26.05";

  # PipeWire and its PulseAudio compatibility server run in Vale's graphical
  # session. Keep Spotifyd in that same user manager: the NixOS spotifyd module
  # uses a DynamicUser system service, which cannot access the private
  # /run/user/1001/pulse socket and results in Connect playback advancing
  # silently without reaching an audio sink.
  xdg.configFile."spotifyd/spotifyd.conf".source = (pkgs.formats.toml { }).generate "spotifyd.conf" {
    global = {
      backend = "pulseaudio";
      bitrate = 320;
      device_name = "TVOS";
      # spotifyd's TOML enum spells the TV variant `t_v`.
      device_type = "t_v";
      # MPRIS is unnecessary for Spotify Connect and avoids a second session
      # D-Bus integration dependency.
      use_mpris = false;
      # Spotify Connect discovers the device by mDNS, then contacts this
      # listener directly. Do not let spotifyd choose a new port after restart.
      zeroconf_port = 57621;
    };
  };

  systemd.user.services.spotifyd = {
    Unit = {
      Description = "spotifyd, a Spotify Connect playback daemon";
      After = [ "pipewire-pulse.service" ];
      Wants = [ "pipewire-pulse.service" ];
    };
    Service = {
      ExecStart = "${pkgs.spotifyd}/bin/spotifyd --no-daemon --cache-path %h/.cache/spotifyd --config-path %h/.config/spotifyd/spotifyd.conf";
      Restart = "always";
      RestartSec = 12;
    };
    # Plasma Bigscreen does not keep graphical-session.target active. The user
    # manager's default target is active for Vale's logged-in session and keeps
    # Spotify Connect available while PipeWire-Pulse remains a dependency.
    Install.WantedBy = [ "default.target" ];
  };

  # Do not use XDG autostart for HyperHDR. systemd's XDG-autostart generator
  # escapes shell command substitutions in Exec=, causing the former portal
  # wait loop to fail before HyperHDR was even launched. A native user unit
  # has the session D-Bus environment and can restart if capture exits.
  systemd.user.services.hyperhdr = {
    Unit = {
      Description = "HyperHDR ambient-lighting service";
      After = [ "pipewire.service" "wireplumber.service" "xdg-desktop-portal.service" ];
      Wants = [ "pipewire.service" "wireplumber.service" "xdg-desktop-portal.service" ];
    };
    Service = {
      ExecStart = "${tvosHyperhdr}/bin/tvos-hyperhdr";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };

  # Bigscreen must own this mutable configuration: selecting a wallpaper
  # writes Image= here. A Home Manager xdg.configFile link points into the
  # read-only Nix store, so it makes selection appear to succeed but prevents
  # the result f1rom ever being applied or persisted.
  home.activation.initializeMutableBigscreenConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    config="$HOME/.config/plasma-org.kde.plasma.bigscreen-appletsrc"
    if [ -L "$config" ]; then
      ${pkgs.coreutils}/bin/rm "$config"
    fi
    if [ ! -e "$config" ]; then
      ${pkgs.coreutils}/bin/mkdir -p "$HOME/.config"
      ${pkgs.coreutils}/bin/cp ${bigscreenConfig} "$config"
      ${pkgs.coreutils}/bin/chmod 0644 "$config"
    fi

    # Plasma allocates containment IDs dynamically. Configure the actual
    # Bigscreen containment instead of assuming it is always [Containments][1]
    # and use separate --group arguments so KConfig writes real nested groups,
    # not literal escaped bracket characters in a group name.
    containment_id="$(${pkgs.gawk}/bin/awk '
      /^\[Containments\]\[[0-9]+\]$/ {
        section = $0
        sub(/^\[Containments\]\[/, "", section)
        sub(/\]$/, "", section)
        candidate = section
      }
      /^plugin=org\.kde\.bigscreen\.homescreen$/ { print candidate; exit }
    ' "$config")"
    if [ -n "$containment_id" ]; then
      kconfig=${pkgs.kdePackages.kconfig}/bin
      "$kconfig/kwriteconfig6" --file "$config" \
        --group Containments --group "$containment_id" \
        --key wallpaperplugin org.kde.image
      "$kconfig/kwriteconfig6" --file "$config" \
        --group Containments --group "$containment_id" \
        --key immutability 0

      current_image="$("$kconfig/kreadconfig6" --file "$config" \
        --group Containments --group "$containment_id" --group Wallpaper \
        --group org.kde.image --group General --key Image || true)"
      if [ -z "$current_image" ]; then
        "$kconfig/kwriteconfig6" --file "$config" \
          --group Containments --group "$containment_id" --group Wallpaper \
          --group org.kde.image --group General \
          --key Image file:///home/vale/Pictures/Wallpapers/rene-aigner-blackkit.jpg
      fi
    fi
  '';

  # These two launchers were temporary, imperative kiosk overrides. They take
  # precedence over the system-wide declarative entries and reference icons
  # that are no longer installed, so remove only these obsolete files.
  home.activation.removeLegacyTvosKioskLaunchers = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ${pkgs.coreutils}/bin/rm -f \
      "$HOME/.local/share/applications/tvos-youtube.desktop" \
      "$HOME/.local/share/applications/tvos-prime-video.desktop" \
      "$HOME/.config/autostart/hyperhdr.desktop"
  '';

  # The encrypted pairing recovery snapshot is decrypted by system sops-nix
  # into /run/secrets with owner Vale. Restore it only if Moonlight's mutable
  # runtime configuration was lost; normal rebuilds never overwrite pairing
  # changes made by Moonlight itself.
  home.activation.restoreMoonlightPairingConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    moonlight_config="$HOME/.config/Moonlight Game Streaming Project/Moonlight.conf"
    if [ ! -e "$moonlight_config" ]; then
      ${pkgs.coreutils}/bin/mkdir -p "$("${pkgs.coreutils}/bin/dirname" "$moonlight_config")"
      ${pkgs.coreutils}/bin/install -m 0600 \
        /run/secrets/moonlight_pairing_config "$moonlight_config"
    fi
  '';

  # Moonlight Qt stores streaming choices in QSettings. Prefer HEVC
  # (VideoCodecConfig::VCC_FORCE_HEVC = 2), but force software decoding
  # (VideoDecoderSelection::VDS_FORCE_SOFTWARE = 2): rpi-hevc-dec currently
  # returns zeroed luma through its V4L2 Request API/SAND path. Preserve the
  # mutable pairing certificate, private key, and host records.
  home.activation.configureMoonlightStreaming = lib.hm.dag.entryAfter [ "restoreMoonlightPairingConfig" ] ''
    moonlight_config="$HOME/.config/Moonlight Game Streaming Project/Moonlight.conf"
    ${pkgs.coreutils}/bin/mkdir -p "$("${pkgs.coreutils}/bin/dirname" "$moonlight_config")"

    if [ -e "$moonlight_config" ]; then
      ${pkgs.gnused}/bin/sed -i \
        -e '/^videocfg=/c\videocfg=2' \
        -e '/^videodec=/c\videodec=2' \
        -e '/^hdr=/c\hdr=false' \
        -e '/^yuv444=/c\yuv444=false' \
        "$moonlight_config"

      for setting in videocfg=2 videodec=2 hdr=false yuv444=false; do
        key="''${setting%%=*}"
        if ! ${pkgs.gnugrep}/bin/grep -q "^''${key}=" "$moonlight_config"; then
          ${pkgs.gnused}/bin/sed -i "/^\[General\]$/a ''${setting}" "$moonlight_config"
        fi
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
  '';


  # Keep Vacuum Tube's TV-oriented playback settings declarative. In
  # particular, it opens fullscreen and prefers H.264 over VP9/AV1. This is
  # often less CPU-intensive on the Pi when hardware decode is unavailable for
  # the stream's default codec.
  xdg.configFile."VacuumTube/config.json".text = builtins.toJSON {
    volume = 100;
    adblock = true;
    sponsorblock = false;
    sponsorblock_uuid = "0ae47e01-3ddd-4cf2-b585-d58d1e38bab7";
    sponsorblock_skip_sponsor = true;
    sponsorblock_skip_selfpromo = false;
    sponsorblock_skip_interaction = false;
    sponsorblock_skip_intro = false;
    sponsorblock_skip_outro = false;
    sponsorblock_skip_preview = false;
    sponsorblock_skip_hook = false;
    sponsorblock_skip_filler = false;
    dearrow = true;
    dislikes = false;
    remove_super_resolution = false;
    hide_shorts = false;
    block_continue_watching = true;
    h264ify = true;
    h264ify_disable_webm = true;
    h264ify_disable_vp8 = true;
    h264ify_disable_vp9 = true;
    h264ify_disable_av1 = true;
    unlock_resolution = false;
    hardware_decoding = true;
    wayland_hdr = false;
    low_memory_mode = false;
    fullscreen = true;
    features_enabled = false;
    music_mode_feature = false;
    music_mode = false;
    ultrawide_feature = false;
    remaining_time_feature = false;
    no_window_decorations = false;
    keep_on_top = false;
    pause_on_blur = false;
    userstyles = false;
    disabled_userstyles = [];
    touch_overlay = true;
    controller_support = true;
    device_discoverability = true;
    auto_update = true;
  };

  # Keep the Bigscreen launcher focused on TVOS applications. Some of these
  # desktop files are supplied transitively by Plasma even after their primary
  # packages are excluded, so a user-level Hidden override is definitive.
  home.file = builtins.listToAttrs (map (desktopId: {
    name = ".local/share/applications/${desktopId}";
    value.text = ''
      [Desktop Entry]
      Hidden=true
    '';
  }) [
    "org.kde.akonadiconsole.desktop"
    "org.kde.akonadiimportwizard.desktop"
    "org.kde.discover.appstreampreview.desktop"
    "org.kde.discover.desktop"
    "org.kde.discover.flatpak.desktop"
    "org.kde.discover.notifier.desktop"
    "org.kde.discover.snap.desktop"
    "org.kde.discover.urlhandler.desktop"
    "org.kde.kmail2.desktop"
    "kmail_view.desktop"
    "org.kde.kmail-refresh-settings.desktop"
    "org.kde.kontact.desktop"
    "org.kde.merkuro.desktop"
    "org.kde.merkuro.calendar.desktop"
    "org.kde.merkuro.contact.desktop"
    "org.kde.merkuro.mail.desktop"
    "org.kde.plasma.emojier.desktop"
    "org.kde.printmanager.desktop"
  ]);

  # Plasma Bigscreen exposes this global action from plasmashell. Keep the
  # ordinary keyboard/CEC Home key and the TV-oriented Tools key bound to it.
  # This must be regular mutable KConfig state: kglobalaccel owns and updates
  # the file while the graphical session is running.
  home.activation.configureBigscreenHomeShortcut = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 \
      --file "$HOME/.config/kglobalshortcutsrc" \
      --group plasmashell \
      --key "Toggle Bigscreen Home Screen" \
      "Home;Tools,Home;Tools,Toggle Bigscreen Home Screen"
  '';
}
