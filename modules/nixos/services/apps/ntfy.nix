{ config, lib, ... }:

# Host settings
# mySystem.apps.ntfy = {
#   enable = true;
#   port = 8080;
#   allowedHosts = "localhost:8080, 127.0.0.1:8080";
# };

let
  inherit (lib) mkOption types;
  cfg = config.mySystem.apps.ntfy;
in

{
  options.mySystem.apps.ntfy = {
    enable = lib.mkEnableOption "ntfy";

    port = mkOption {
      type = types.port;
      default = 8080;
      # Listening port for Ntfy
    };

    allowedHosts = mkOption {
      type = types.str;
      default = "localhost:${toString cfg.port}, 127.0.0.1:${toString cfg.port}";
    };
  };
  config = lib.mkIf cfg.enable {
    services.ntfy-sh = {
      enable = true;
      settings = {
        base-url = "https://ntfy.kearnslab.com/";
        behind-proxy = false;
        listen-http = "0.0.0.0:${toString cfg.port}";
      };
    };
  };
}
