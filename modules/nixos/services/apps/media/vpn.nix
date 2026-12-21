{ config, lib, ... }:

let
  cfg = config.mySystem.media;
in
{
  config = lib.mkIf cfg.enable {
    sops.secrets.nord_token = {
      sopsFile = cfg.nordSecretsFile;
      mode = "0400";
      owner = "root";
    };

    services.vpnConfinement = {
      enable = true;
      namespaces.downloads = {
        enable = true;
        wireguard.interface = "wg-downloads";
        # NordVPN's own resolvers. Strict mode writes these into the
        # namespace-local resolv.conf, so DNS never leaves the tunnel.
        dns.servers = [
          "103.86.96.100"
          "103.86.99.100"
        ];
        # Nord hands out a hostname endpoint. Allow it and re-resolve it
        # periodically so a Nord IP change does not silently kill the tunnel.
        wireguard.allowHostnameEndpoints = true;
        # Adds a host-veth ingress rule for RPC; it is not a LAN listener.
        publishToHost.tcp = [ 9091 ];
      };
    };

    networking.wireguard.interfaces.wg-downloads = {
      privateKeyFile = config.sops.secrets.nord_token.path;
      ips = [ "10.5.0.2/16" ];
      dynamicEndpointRefreshSeconds = 300;
      peers = [
        {
          publicKey = "tghi121cUWpbbgOkzoiPBHQNgq8cIVPufTpKnH6uPz0=";
          endpoint = "boston.us.wg.nordhold.net:51820";
          # Default route inside the namespace, so every download connection leaves through Nord.
          allowedIPs = [ "0.0.0.0/0" ];
          # Keeps the NAT mapping alive so the tunnel survives idle periods behind the home router.
          persistentKeepalive = 25;
        }
      ];
    };

    systemd.services."wireguard-wg-downloads" = {
      after = [ "sops-install-secrets.service" ];
      wants = [ "sops-install-secrets.service" ];
    };
  };
}
