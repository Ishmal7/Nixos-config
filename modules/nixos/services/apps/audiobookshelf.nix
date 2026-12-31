{ config, lib, ... }:

# Host settings
# mySystem.apps.audiobookshelf = {
#   enable = true;
#   port = 8000;
#   host = "0.0.0.0";
# };

let
  inherit (lib) mkOption types;
  cfg = config.mySystem.apps.audiobookshelf;
in

{
  options.mySystem.apps.audiobookshelf = {
    enable = lib.mkEnableOption "audiobookshelf";

    port = mkOption {
      type = types.port;
      default = 8000;
      description = "Port Audiobookshelf listens on.";
    };

    host = mkOption {
      type = types.str;
      default = "0.0.0.0";
      description = "Address Audiobookshelf binds to.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.audiobookshelf = {
      enable = true;
      inherit (cfg) port host;
      openFirewall = true;
    };

    # allows abs to have access to the media stack on the nas
    users.users.audiobookshelf.extraGroups = [ "truenas-media" ];
  };
}
