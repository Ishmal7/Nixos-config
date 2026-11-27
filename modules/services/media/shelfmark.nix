{ config, lib, ... }:

let
  cfg = config.myOptions.media;
  root = cfg.mediaRoot;
in
{
  config = lib.mkIf cfg.enable {
    services.shelfmark = {
      enable = true;
      openFirewall = true;
      environment = {
        FLASK_HOST = "0.0.0.0";
        FLASK_PORT = 8084;
        INGEST_DIR = "${root}/media/books";
        PROWLARR_ENABLED = "true";
        PROWLARR_URL = "http://127.0.0.1:9696";
        PROWLARR_TORRENT_CLIENT = "transmission";
        TRANSMISSION_URL = "http://127.0.0.1:9091";
        TRANSMISSION_DOWNLOAD_DIR = "${root}/media/Downloads";
        TMP_DIR = "${root}/media/Downloads/.shelfmark-tmp";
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
        EnvironmentFile = [ (builtins.toPath config.sops.templates.shelfmark_env.path) ];
        DynamicUser = lib.mkForce false;
        PrivateUsers = lib.mkForce false;
        User = "shelfmark";
        Group = "truenas-media";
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
