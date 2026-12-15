{ lib, ... }:

{
  imports = [
    ./alacritty.nix
    ./hyprland
    ./noctalia
  ];

  # Gates GUI configuration and packages in the user profile; host-bridge.nix
  # defaults it from the host's desktop environment.
  options.myUser.desktop.enable = lib.mkEnableOption "desktop user configuration and GUI packages";
}
