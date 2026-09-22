{ config, pkgs, ... }:
{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Vale";
        email = "valentin.springer99@gmail.com";
      };
      pull.rebase = true;
      rebase = {
        autoStash = true;
      };
      core = {
        autocrlf = "input"; # Use Linux Line Endings
        editor = "hx";
        pager = "delta";
      };
      interactive.diffFilter = "delta --color-only";
      delta = {
        features = "side-by-side line-numbers";
        navigate = true;
      };
      init.defaultBranch = "develop";
    };
  };

  home.packages = with pkgs; [
    coreutils # Core utils in Rust
    zoxide # smarter cd command
    starship # better prompt
    dust
    git
    gnumake # Help make Projects
    delta # Better Diff
    helix # Editor
    zellij # Terminal Multiplexer
    gitui # Ui for Git
    yazi # File Explorer
  ];

  # Home Manager is pretty good at managing dotfiles. The primary way to manage plain files is through 'home.file'.
  home.file = {
    ".bashrc".source = ./../dotfiles/bashrc;
    ".bashrc.d/.keep".text = "";
    ".config/yazi/yazi.toml".source = ./../dotfiles/yazi.toml;
    ".config/zellij/".source = ./../dotfiles/zellij;
    ".config/helix/".source = ./../dotfiles/helix;
    ".config/starship.toml".source = ./../dotfiles/starship.toml;
  };

  home.sessionVariables = {
    EDITOR = "hx";
    VISUAL = "hx";
  };
}
