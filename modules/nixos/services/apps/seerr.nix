{ config, lib, ... }:

let
  inherit (lib) mkOption types;
  cfg = config.mySystem.apps.seerr;
in

{
  options.mySystem.apps.seerr = {
    enable = lib.mkEnableOption "seerr";

    port = mkOption {
      type = types.port;
      default = 5055;
      description = "Port Seerr listens on.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.seerr = {
      enable = true;
      inherit (cfg) port host;
      openFirewall = true;
    };
  };
}
