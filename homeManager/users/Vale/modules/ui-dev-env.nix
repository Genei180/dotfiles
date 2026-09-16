{ config, pkgs, ... }:

{
  imports = [
    ./../../../modules/codium.nix
  ];

  programs.vscodium.profiles.default = {
    extensions = with pkgs.vscode-extensions; [
      # UI / frontend development
      svelte.svelte-vscode

      # Nix
      jnoortheen.nix-ide

      # Add more declarative extensions here
      continue.continue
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
    nodejs_24
    git
    shellcheck
  ];
}
