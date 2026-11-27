{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.myOptions.media;
  root = cfg.mediaRoot;
  ns = config.services.vpnConfinement.namespaces.downloads;
in
{
  config = lib.mkIf cfg.enable {
    services.transmission = {
      enable = true;
      package = pkgs.transmission_4;
      user = "transmission";
      group = "truenas-media";
      home = "/var/lib/transmission";
      credentialsFile = builtins.toPath config.sops.templates.transmission_rpc.path;
      openPeerPorts = false;
      openRPCPort = false;
      settings = {
        download-dir = "${root}/media/Downloads";
        incomplete-dir = "${root}/media/Downloads/.incomplete";
        incomplete-dir-enabled = true;
        watch-dir = "${root}/torrents";
        watch-dir-enabled = true;
        trash-original-torrent-files = true;
        rpc-bind-address = ns.derived.hostLink.nsAddressIPv4;
        rpc-port = 9091;
        rpc-authentication-required = true;
        rpc-whitelist-enabled = true;
        rpc-whitelist = ns.derived.hostLink.hostAddressIPv4;
        rpc-host-whitelist-enabled = true;
        rpc-host-whitelist = "localhost,127.0.0.1";
        port-forwarding-enabled = false;
        peer-port = 51413;
        peer-port-random-on-start = false;
        dht-enabled = true;
        pex-enabled = true;
        lpd-enabled = false;
        umask = 2;
      };
    };

    systemd.services.transmission = {
      after = [ "sops-install-secrets.service" ];
      wants = [ "sops-install-secrets.service" ];
      vpn = {
        enable = true;
        namespace = "downloads";
        hardeningProfile = "strict";
      };
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = "30s";
      };
    };
  };
}
