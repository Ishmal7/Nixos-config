{ config, lib, ... }:

# Host settings
# mySystem.apps.lubelogger = {
#   enable = true;
#   port = 5000;
# };

let
  inherit (lib) mkOption types;
  cfg = config.mySystem.apps.lubelogger;
in

{
  options.mySystem.apps.lubelogger = {
    enable = lib.mkEnableOption "lubelogger";

    port = mkOption {
      type = types.port;
      default = 5000;
      description = "Listening port for Lubelogger";
    };
  };
  config = lib.mkIf cfg.enable {
    services.lubelogger = {
      enable = true;
      inherit (cfg) port;
      # No reverse proxy yet: expose directly on the LAN.
      listenAddress = "0.0.0.0";
      openFirewall = true;
    };
  };
}
