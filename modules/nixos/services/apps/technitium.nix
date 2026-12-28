{ config, lib, ... }:

let
  inherit (lib)
    mkEnableOption
    mkOption
    mkIf
    optional
    types
    ;
  cfg = config.mySystem.apps.technitium;
in
{
  options.mySystem.apps.technitium = {
    enable = mkEnableOption "Technitium DNS Server";

    openFirewall = mkOption {
      type = types.bool;
      default = true;
      description = "Open DNS (port 53, TCP and UDP) in the firewall.";
    };

    exposeWebUI = mkOption {
      type = types.bool;
      default = false;
      description = "Also open the web console (port 5380) in the firewall.";
    };
  };
  config = mkIf cfg.enable {
    services.technitium-dns-server = {
      enable = true;
      inherit (cfg) openFirewall;
      firewallUDPPorts = [ 53 ];
      firewallTCPPorts = [ 53 ] ++ optional cfg.exposeWebUI 5380; #change to 53443 when setting up reverse proxy
    };

    # Free port 53 if systemd-resolved is in use
    services.resolved.settings.Resolve.DNSStubListener = "no";
  };
}

