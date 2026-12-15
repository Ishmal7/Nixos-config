{
  lib,
  config,
  osConfig,
  ...
}:
{
  config = lib.mkIf (osConfig.mySystem.desktop.environment == "hyprland") {

    wayland.windowManager.hyprland = {
      enable = true;
      # Use the system Hyprland package; installing the HM one too creates a duplicate session entry.
      package = null;
      # Session units belong to UWSM (withUWSM = true); HM must not generate its own.
      systemd.enable = false;
      # The system xdg.portal owns the portal; HM would duplicate it.
      portalPackage = null;
      configType = "lua"; # 🌟 Explicitly targeting modern Hyprland Lua structures
      extraConfig = builtins.readFile ./hyprland.lua;
    };
  };
}
