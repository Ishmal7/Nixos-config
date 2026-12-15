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
  config = lib.mkIf (cfg == "cosmic") {
    # 1. Enable the COSMIC Desktop Environment Module
    services.desktopManager.cosmic.enable = true;

    # Use cosmic-greeter as your display manager (supports picking Hyprland or COSMIC)
    services.displayManager.cosmic-greeter.enable = true;

    # Recommended Optimization from NixOS wiki
    services.system76-scheduler.enable = true;

    # Inert while programs.firefox.enable is false (Firefox comes from packages.nix); enable the module for this to apply.
    programs.firefox.preferences = {
      # disable libadwaita theming for Firefox
      "widget.gtk.libadwaita-colors.enabled" = false;
    };
  };
}
