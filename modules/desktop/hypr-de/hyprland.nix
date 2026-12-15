{
  config,
  lib,
  inputs,
  ...
}:

let
  cfg = config.myOptions.desktop.environment;
in
{
  config = lib.mkIf (cfg == "hyprland") {

    # withUWSM routes the session through systemd so graphical-session.target is set; Xwayland is kept for X11-only apps.
    programs.hyprland = {
      enable = true;
      withUWSM = true; # recommended for most users
      xwayland.enable = true; # Xwayland can be disabled.
    };

    services.displayManager.enable = true;

    # Needed for file pickers, screen sharing
    xdg.portal = {
      enable = true;
      extraPortals = [
        # GTK portal supplies file pickers and screen sharing where no native portal exists.
        pkgs.xdg-desktop-portal-gtk
      ];
    };
  };
}
