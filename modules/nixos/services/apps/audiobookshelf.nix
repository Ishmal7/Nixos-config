{ config, lib, ... }:

let
  inherit (lib) mkOption types;
  cfg = config.mySystem.apps.audiobookshelf;
in

{
  options.mySystem.apps.audiobookshelf = {
    enable = lib.mkEnableOption "audiobookshelf";

    ports = mkOption {
      type = types.port;
      default = 8000;
    };

    # Comma seperated host heades that service accepts
    hosts = mkOption {
      type = types.str;
      default = "0.0.0.0"; # to be changed after fill migration
    };
  };

  config = lib.mkIf cfg.enable {
    services.audiobookshelf = {
      enable = true;
      inherit (cfg) port;
      host = cfg.allowedHosts;
      openFirewall = true;
    };
  };

  # allows abs to have access to the media stack on the nas
  users.users.audiobookshelf.extraGroups = [ "truenas-media" ];
}
