{ pkgs, config, lib, ... }:

let
  inherit (lib) mkOption mkEnableOption mkIf;
  cfg = config.mySystem.apps.audiobookshelf;
in

{
  options.mySystem.apps.audiobookshelf = {
    enable =  lib.mkEnableOption "audiobookshelf";

    # service port
    ports = mkOption {
      type = types.port;
      default = 8000;
    };

    # Comma seperated host heades that service accepts
    allowedHosts = mkOption {
      type = types.str;
      default = "localhost:${toString cfg.port}, 127.001:${toString cfg.port}"
    };
  };

  config = lib.mkIf cfg.enable {
    services.audiobookshelf = {
      enable = true;
      port = cfg.port;
      host = cfg.allowedHosts;
      openFirewall = true;
    };
  };
  
  # allows abs to have access to the media stack on the nas     
  users.users.audiobookshelf.extraGroups = [ "truenas-media" ];
}
