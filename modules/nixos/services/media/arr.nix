{ config, lib, ... }:

{
  config = lib.mkIf config.mySystem.media.enable {
    # Prowlarr gets its API key from sops; Sonarr and Radarr have no auth here and rely on LAN-only exposure.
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
