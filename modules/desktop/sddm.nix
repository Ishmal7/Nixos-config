{
  pkgs,
  config,
  lib,
  ...
}:
{
  config = lib.mkIf (config.myOptions.desktop.environment == "hyprland") {
    environment.systemPackages = with pkgs; [
      sddm-chili-theme
      sddm-astronaut
      # The astronaut theme imports Qt5 graphical effects at runtime.
      qt5.qtgraphicaleffects
    ];

    #services.xserver.enable = true;
    services.displayManager.sddm = {
      enable = true;
      # Runs the greeter on Wayland; required to start a Hyprland session without an X server.
      wayland.enable = true;
      theme = "sddm-astronaut-theme";
      # Theme assets must be in the greeter's own environment; a system package alone is not visible to SDDM.
      extraPackages = [ pkgs.sddm-astronaut ];
    };
  };
}
