{ config, lib, ... }:

let
  cfg = config.myOptions.media;
  ns = config.services.vpnConfinement.namespaces.downloads;
in
{
  config = lib.mkIf cfg.enable {
    services.nginx = {
      enable = true;
      virtualHosts.transmission = {
        listen = [
          {
            addr = "0.0.0.0";
            port = 9091;
          }
        ];
        locations."/" = {
          proxyPass = "http://${ns.derived.hostLink.nsAddressIPv4}:9091";
          extraConfig = "proxy_set_header Host localhost;";
        };
      };
    };

    networking.firewall.allowedTCPPorts = [ 9091 ];
  };
}
