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
in
{
  home.username = "vale";
  home.homeDirectory = lib.mkForce "/home/vale";
  home.stateVersion = "26.05";

  # Bigscreen must own this mutable configuration: selecting a wallpaper
  # writes Image= here. A Home Manager xdg.configFile link points into the
  # read-only Nix store, so it makes selection appear to succeed but prevents
  # the result from ever being applied or persisted.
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
      "$HOME/.local/share/applications/tvos-prime-video.desktop"
  '';

  # PipeWire/portal capture must be launched by Plasma as a graphical-session
  # application, rather than as a service/daemon. XDG autostart is not a
  # Bigscreen launcher tile; it only starts HyperHDR after the Wayland session
  # is available, with the real session D-Bus and Wayland environment.
  xdg.configFile."autostart/hyperhdr.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=HyperHDR
    Comment=Ambient lighting service
    # Bigscreen can run XDG autostart entries before its portal backend has
    # claimed org.freedesktop.portal.Desktop. Wait for ScreenCast specifically
    # and force HyperHDR's application mode before asking PipeWire for capture.
    Exec=${pkgs.bash}/bin/bash -c 'for attempt in $(${pkgs.coreutils}/bin/seq 1 30); do ${pkgs.systemd}/bin/busctl --user introspect org.freedesktop.portal.Desktop /org/freedesktop/portal/desktop org.freedesktop.portal.ScreenCast >/dev/null 2>&1 && exec ${pkgs.hyperhdr}/bin/hyperhdr --desktop --pipewire --userdata /home/vale/.config/hyperhdr; ${pkgs.coreutils}/bin/sleep 1; done; exit 1'
    Terminal=false
    NoDisplay=true
    X-GNOME-Autostart-enabled=true
    X-KDE-autostart-after=panel
  '';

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
