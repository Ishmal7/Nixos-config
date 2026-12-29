{
  config,
  lib,
  pkgs,
  ...
}:

# Host settings
# mySystem.apps.adguardhome = {
#   enable = true;
#   openDNSFirewall = true;
#   router = { ip = "192.168.178.1"; domain = "lan.box"; };
#   rewrites."*.home.arpa" = "192.168.178.100";
# };

let
  inherit (lib)
    mkEnableOption
    mkOption
    mkIf
    optional
    optionals
    optionalAttrs
    mapAttrsToList
    recursiveUpdate
    types
    ;

  cfg = config.mySystem.apps.adguardhome;

  # YAML helper. yaml.type accepts any value that can be written as YAML.
  yaml = pkgs.formats.yaml { };

  # true when a router address has been given.
  hasRouter = cfg.router.ip != null;

  # Builds one blocklist entry from an ID number and a display name.
  blocklist = id: name: {
    inherit id name;
    enabled = true;
    url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_${toString id}.txt";
  };

  baseSettings = {
    dns = {
      # Servers that answer the queries AdGuard does not block.
      # These use DNS-over-HTTPS, so the queries are encrypted.
      upstream_dns = [
        "https://dns.quad9.net/dns-query"
        "https://cloudflare-dns.com/dns-query"
      ]
      ++ optional hasRouter "[/${cfg.router.domain}/]${toString cfg.router.ip}";

      bootstrap_dns = [
        "9.9.9.9"
        "149.112.112.112"
      ];
    }
    // optionalAttrs hasRouter {
      use_private_ptr_resolvers = true;
      local_ptr_upstreams = [ cfg.router.ip ];
    };

    filtering = {
      protection_enabled = true; # master switch for blocking
      filtering_enabled = true; # apply blocklists and rules

      # DNS rewrites: return your own answer for a domain.
      # mapAttrsToList turns { "a.lan" = "1.2.3.4"; } into
      # [ { domain = "a.lan"; answer = "1.2.3.4"; enabled = true; } ]
      rewrites = mapAttrsToList (domain: answer: {
        inherit domain answer;
        enabled = true;
      }) cfg.rewrites;
    };

    # Calls the blocklist helper once per list.
    filters = [
      (blocklist 1 "AdGuard DNS filter")
      (blocklist 2 "AdAway Default Blocklist")
      (blocklist 11 "Malicious URL Blocklist (URLhaus)")
    ];
  };
in
{
  options.mySystem.apps.adguardhome = {
    enable = mkEnableOption "AdGuard Home";

    host = mkOption {
      type = types.str;
      default = "0.0.0.0";
      description = "Web interface bind address."; # 0.0.0.0 = all IPv4 interfaces
    };

    port = mkOption {
      type = types.port;
      default = 3000;
      description = "Web interface port.";
    };

    openFirewall = mkOption {
      type = types.bool;
      default = false;
      description = "Open the web interface port.";
    };

    openDNSFirewall = mkOption {
      type = types.bool;
      default = true;
      description = "Open TCP and UDP 53.";
    };

    mutableSettings = mkOption {
      type = types.bool;
      default = true;
      description = "Keep web interface changes.";
    };

    # nullOr means "either null or this type".
    router.ip = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Router DNS address.";
    };

    router.domain = mkOption {
      type = types.str;
      default = "lan";
      description = "Local domain the router resolves.";
    };

    # attrsOf str is a set of name = "text" pairs.
    rewrites = mkOption {
      type = types.attrsOf types.str;
      default = { };
      description = "DNS rewrites: domain to address.";
    };

    # Escape hatch for any AdGuard setting not listed above.
    settings = mkOption {
      inherit (yaml) type;
      default = { };
      description = "Extra settings, merged over the defaults.";
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.openFirewall && !cfg.mutableSettings -> (cfg.settings.users or { }) != { };
        message = "AdGuard Home: declare settings.users before exposing the web UI.";
      }
    ];

    # Pass our values to the module that ships with NixOS.
    services.adguardhome = {
      enable = true;
      inherit (cfg) openFirewall mutableSettings;
      settings = recursiveUpdate (recursiveUpdate baseSettings cfg.settings) {
        http.address = "${cfg.host}:${toString cfg.port}";
      };
    };

    # DNS uses port 53, mostly over UDP, with TCP for some queries.
    # "optionals" returns the whole list or an empty one.
    networking.firewall = {
      allowedUDPPorts = optionals cfg.openDNSFirewall [ 53 ];
      allowedTCPPorts = optionals cfg.openDNSFirewall [ 53 ];
    };

    # Stop systemd-resolved's local listener from occupying port 53.
    services.resolved.settings.Resolve.DNSStubListener = "no";
  };
}
