{ config, pkgs, ... }:

{
  imports = [
    ./../../../modules/ui.nix
    ./../../../modules/codium.nix
  ];

  programs.vscodium.profiles.default = {
    extensions = with pkgs.vscode-extensions; [
      # UI / frontend development
      svelte.svelte-vscode

      # Nix
      jnoortheen.nix-ide

      # Cline
      saoudrizwan.claude-dev

      # Rust Language Server
      rust-lang.rust-analyzer
    ];
  };

  # Home Manager is pretty good at managing dotfiles. The primary way to manage plain files is through 'home.file'.
  home.file = {
    ".config/VSCodium/User/settings.json".source = ./../dotfiles/vs-code-settings.json;
  };

  xdg.desktopEntries.vscodium = {
    name = "VSCodium";
    genericName = "Text Editor";
    comment = "Code Editing. Redefined.";
    exec = "codium --new-window %F";
    icon = "vscodium";
    terminal = false;

    categories = [
      "Utility"
      "TextEditor"
      "Development"
      "IDE"
    ];

    mimeType = [
      "text/plain"
      "inode/directory"
    ];
  };

  home.packages = with pkgs; [
    wallust
  ];

  sops.secrets.wallhaven_api_key.sopsFile = ./../../../../secrets/wallhaven.yaml;

  home.file.".config/rofi/config.rasi".source = ./../dotfiles/rofi/config.rasi;
  home.file.".config/wallust/".source = ./../dotfiles/wallust;

  wallhavenSync = {
    enable = true;
    apiKey = "$(cat ${config.sops.secrets.wallhaven_api_key.path})";
    dest = "$HOME/Nextcloud/ValesCloud/Wallpapers/";
    username = "Genei180";
  };

  set_wallpaper = {
    enable = true;
    wallpaperDir = "${config.home.homeDirectory}/Nextcloud/ValesCloud/Wallpapers/";
  };

  systemd.user.services.wallpaper-timer = {
    Unit = {
      Description = "Set a random wallpaper";
      After = [ "awww.service" ];
      Wants = [ "awww.service" ];
    };

    Service = {
      Type = "oneshot";
      ExecStart = "/etc/profiles/per-user/vale/bin/set_wallpaper";
      StandardOutput = "journal";
      StandardError = "journal";
    };

    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.timers.wallpaper-timer = {
    Unit.Description = "Timer to periodically change wallpaper";

    Timer = {
      Unit = "wallpaper-timer.service";
      OnCalendar = "*-*-* *:00/30:00";
      Persistent = true;
    };

    Install.WantedBy = [ "timers.target" ];
  };
}
