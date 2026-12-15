{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.mySystem.media;
  root = cfg.mediaRoot;
  ns = config.services.vpnConfinement.namespaces.downloads;
in
{
  config = lib.mkIf cfg.enable {
    sops.secrets.transmission_rpc_username = {
      sopsFile = cfg.secretsFile;
      mode = "0400";
      owner = "root";
    };

    sops.secrets.transmission_rpc_password = {
      sopsFile = cfg.secretsFile;
      mode = "0400";
      owner = "root";
    };

    sops.templates.transmission_rpc = {
      content = ''
        {"rpc-username":"${config.sops.placeholder.transmission_rpc_username}","rpc-password":"${config.sops.placeholder.transmission_rpc_password}"}
      '';
      mode = "0400";
      # Rotating the RPC password restarts Transmission so it picks up the new credentials.
      restartUnits = [ "transmission.service" ];
    };

    services.transmission = {
      enable = true;
      package = pkgs.transmission_4;
      user = "transmission";
      group = "truenas-media";
      home = "/var/lib/transmission";
      # Sops template renders the RPC password at boot; this file is the only credential source.
      credentialsFile = builtins.toPath config.sops.templates.transmission_rpc.path;
      # Inbound peers are impossible behind the tunnel, so the stack relies on outgoing connections and DHT.
      openPeerPorts = false;
      # RPC is bound to the namespace address; the host reaches it through nginx on 9091.
      openRPCPort = false;
      settings = {
        download-dir = "${root}/media/Downloads";
        incomplete-dir = "${root}/media/Downloads/.incomplete";
        # Partial downloads stay hidden from the *arr importers until complete.
        incomplete-dir-enabled = true;
        watch-dir = "${root}/torrents";
        watch-dir-enabled = true;
        # Deletes torrents added via watch-dir after loading, so the folder does not re-add them.
        trash-original-torrent-files = true;
        # Binds RPC inside the VPN namespace; the host reaches it only through the veth link.
        rpc-bind-address = ns.derived.hostLink.nsAddressIPv4;
        rpc-port = 9091;
        rpc-authentication-required = true;
        rpc-whitelist-enabled = true;
        # Only the host-side veth may use RPC; with rpc-host-whitelist this makes nginx the only possible client.
        rpc-whitelist = ns.derived.hostLink.hostAddressIPv4;
        rpc-host-whitelist-enabled = true;
        # Checks the HTTP Host header, not the client IP; nginx rewrites Host to localhost.
        rpc-host-whitelist = "localhost,127.0.0.1";
        port-forwarding-enabled = false;
        peer-port = 51413;
        peer-port-random-on-start = false;
        dht-enabled = true;
        pex-enabled = true;
        lpd-enabled = false;
        # Group-writable files so the *arr apps and shelfmark can rename and move them.
        umask = 2;
      };
    };

    systemd.services.transmission = {
      after = [ "sops-install-secrets.service" ];
      wants = [ "sops-install-secrets.service" ];
      # vpn-confinement drops the service into the namespace; if the tunnel is down it has no network at all.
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
