{ config, lib, ... }:

let
  ns = config.services.vpnConfinement.namespaces.downloads;
in
{
  config = lib.mkIf config.mySystem.media.enable {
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
          # Host nginx forwards into the VPN namespace; Transmission itself is never reachable from the LAN.
          proxyPass = "http://${ns.derived.hostLink.nsAddressIPv4}:9091";
          extraConfig = "proxy_set_header Host localhost;";
        };
      };
    };

    # Only the proxy port is opened; the namespace address stays unreachable from outside.
    networking.firewall.allowedTCPPorts = [ 9091 ];
  };
}
