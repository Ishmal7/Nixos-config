{ config, lib, ... }:

let
  cfg = config.mySystem.media;
  root = cfg.mediaRoot;
in
{
  config = lib.mkIf cfg.enable {
    sops.templates.shelfmark_env = {
      content = ''
        TRANSMISSION_USERNAME=${config.sops.placeholder.transmission_rpc_username}
        TRANSMISSION_PASSWORD=${config.sops.placeholder.transmission_rpc_password}
        PROWLARR_API_KEY=${config.sops.placeholder.prowlarr_api_key}
      '';
      mode = "0400";
      restartUnits = [ "shelfmark.service" ];
    };

    services.shelfmark = {
      enable = true;
      # Exposes 8084 on all interfaces; Shelfmark has no authentication of its own.
      openFirewall = true;
      environment = {
        # Binds every interface; openFirewall above is what actually makes it reachable from the LAN.
        FLASK_HOST = "0.0.0.0";
        FLASK_PORT = 8084;
        INGEST_DIR = "${root}/media/books";
        PROWLARR_ENABLED = "true";
        # Loopback works because shelfmark shares the host network namespace, unlike Transmission.
        PROWLARR_URL = "http://127.0.0.1:9696";
        PROWLARR_TORRENT_CLIENT = "transmission";
        TRANSMISSION_URL = "http://127.0.0.1:9091";
        TRANSMISSION_DOWNLOAD_DIR = "${root}/media/Downloads";
        TMP_DIR = "${root}/media/Downloads/.shelfmark-tmp";
        # CIFS does not support hardlinks, so shelfmark must copy instead of linking.
        HARDLINK_TORRENTS = "false";
        HARDLINK_TORRENTS_AUDIOBOOK = "false";
      };
    };

    users.users.shelfmark = {
      isSystemUser = true;
      group = "truenas-media";
      home = "/var/lib/shelfmark";
    };

    systemd.services.shelfmark = {
      after = [ "sops-install-secrets.service" ];
      wants = [ "sops-install-secrets.service" ];
      serviceConfig = {
        # If the sops template is missing the unit fails instead of running unauthenticated.
        EnvironmentFile = [ (builtins.toPath config.sops.templates.shelfmark_env.path) ];
        # Keeps a stable uid that can own the NAS files; DynamicUser would break the CIFS permissions.
        DynamicUser = lib.mkForce false;
        PrivateUsers = lib.mkForce false;
        User = "shelfmark";
        Group = "truenas-media";
        # Group-writable output (0007) so the *arr apps and shelfmark can move the same files.
        UMask = lib.mkForce "0007";
        ReadWritePaths = [
          "${root}/media/books"
          "${root}/media/Downloads"
        ];
        Restart = "on-failure";
        RestartSec = "30s";
      };
    };
  };
}
