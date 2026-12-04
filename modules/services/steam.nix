{
  pkgs,
  config,
  lib,
  ...
}:

let
  cfg = config.myOptions.gaming;
in
{
  options.myOptions.gaming = {
    enable = lib.mkEnableOption "gaming";
  };

  config = lib.mkIf cfg.enable {

    programs.steam = {
      enable = true;
      # Keeps Steam's inbound ports closed; Remote Play then works only over LAN or Tailscale.
      remotePlay.openFirewall = false;
      # No game servers are hosted here; keeping it closed avoids extra inbound ports.
      dedicatedServer.openFirewall = false;

      extraCompatPackages = with pkgs; [
        # GE bundles fixes missing from Valve's Proton; used for titles that need newer patches.
        proton-ge-bin
      ];
    };

    programs.gamemode.enable = true;

    hardware.graphics = {
      enable = true;
      # Proton and Wine need 32-bit GL/Vulkan; without it most games fail to start even though Steam launches.
      enable32Bit = true;
    };
  };
}
