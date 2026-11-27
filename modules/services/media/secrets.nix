{ config, lib, ... }:

let
  cfg = config.myOptions.media;
  mediaSecrets = ../../../secrets/media.yaml;
in
{
  config = lib.mkIf cfg.enable {
    sops.secrets = {
      nordvpn_wg_private_key = {
        sopsFile = mediaSecrets;
        mode = "0400";
        owner = "root";
      };

      transmission_rpc_username = {
        sopsFile = mediaSecrets;
        mode = "0400";
        owner = "root";
      };

      transmission_rpc_password = {
        sopsFile = mediaSecrets;
        mode = "0400";
        owner = "root";
      };

      prowlarr_api_key = {
        sopsFile = mediaSecrets;
        mode = "0400";
        owner = "root";
      };
    };

    sops.templates = {
      transmission_rpc = {
        content = ''
          {"rpc-username":"${config.sops.placeholder.transmission_rpc_username}","rpc-password":"${config.sops.placeholder.transmission_rpc_password}"}
        '';
        mode = "0400";
        restartUnits = [ "transmission.service" ];
      };

      prowlarr_env = {
        content = ''
          PROWLARR__AUTH__APIKEY=${config.sops.placeholder.prowlarr_api_key}
        '';
        mode = "0400";
        restartUnits = [ "prowlarr.service" ];
      };

      shelfmark_env = {
        content = ''
          TRANSMISSION_USERNAME=${config.sops.placeholder.transmission_rpc_username}
          TRANSMISSION_PASSWORD=${config.sops.placeholder.transmission_rpc_password}
          PROWLARR_API_KEY=${config.sops.placeholder.prowlarr_api_key}
        '';
        mode = "0400";
        restartUnits = [ "shelfmark.service" ];
      };
    };
  };
}
