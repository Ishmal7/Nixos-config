{ config, lib, ... }:

let
  cfg = config.myOptions.media;
in
{
  config = lib.mkIf cfg.enable {
    services.vpnConfinement = {
      enable = true;
      namespaces.downloads = {
        enable = true;
        wireguard.interface = "wg-downloads";
        dns.servers = [
          "103.86.96.100"
          "103.86.99.100"
        ];
        publishToHost.tcp = [ 9091 ];
      };
    };

    networking.wireguard.interfaces.wg-downloads = {
      privateKeyFile = config.sops.secrets.nordvpn_wg_private_key.path;
      ips = [ "10.0.0.2/32" ];
      peers = [
        {
          publicKey = "82mHWUiLcZUtgHut8zeEdb9Phu4AMg3b1vU6uQo2IT4=";
          endpoint = "192.0.2.1:51820";
          allowedIPs = [ "0.0.0.0/0" ];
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
