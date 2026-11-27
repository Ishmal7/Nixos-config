{ config, ... }:

{
  config = {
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
      after = [ "sops-install-secrets.service" ];
      wants = [ "sops-install-secrets.service" ];
    };
  };
}
