{ config, lib, ... }:

let
  cfg = config.mySystem.media;
in
{
  config = lib.mkIf cfg.enable {
    # Prowlarr gets its API key from sops; Sonarr and Radarr have no auth here and rely on LAN-only exposure.
    sops.secrets.prowlarr_api_key = {
      sopsFile = cfg.secretsFile;
      mode = "0400";
      owner = "root";
    };

    sops.templates.prowlarr_env = {
      content = ''
        PROWLARR__AUTH__APIKEY=${config.sops.placeholder.prowlarr_api_key}
      '';
      mode = "0400";
      restartUnits = [ "prowlarr.service" ];
    };

    services.prowlarr = {
      enable = true;
      openFirewall = true;
      environmentFiles = [ (builtins.toPath config.sops.templates.prowlarr_env.path) ];
    };

    services.sonarr = {
      enable = true;
      openFirewall = true;
      group = "truenas-media";
    };

    services.radarr = {
      enable = true;
      openFirewall = true;
      group = "truenas-media";
    };

    systemd.services.prowlarr = {
      # Prowlarr reads a sops template at start; without this ordering it can come up with an empty key.
      after = [ "sops-install-secrets.service" ];
      wants = [ "sops-install-secrets.service" ];
    };
  };
}
