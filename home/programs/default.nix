{ pkgs, config, ... }:

{
  imports = [
    ./fastfetch.nix
    ./alacritty.nix
    ./git.nix
    ./neovim.nix
    ./ssh.nix
    ./starship.nix
    ./opencode.nix
  ];
}
