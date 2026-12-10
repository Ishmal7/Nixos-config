{ pkgs, inputs, ... }:

{
  home.username = "james";
  home.homeDirectory = "/home/james";
  # Home Manager migration anchor; bump only deliberately, since it can rewrite config formats.
  home.stateVersion = "26.11";
  home.packages = with pkgs; [
    deluge
    discord
    mgba
    obs-studio
    spotify
    # Installed here because programs.opencode is config-only (package = null).
    opencode-desktop
  ];

  imports = [
    inputs.noctalia.homeModules.default
    ../../home/programs/default.nix
    ../../home/hypr-de/default.nix
    ../../home/noctalia/default.nix
  ];

  programs.fzf.enable = true;
  # Manages ~/.bashrc; starship's bash integration is injected into it automatically.
  programs.bash.enable = true;
}
