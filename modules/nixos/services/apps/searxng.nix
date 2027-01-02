{
  config,
  lib,
  pkgs,
  ...
}:

# Host settings
# mySystem.apps.searxng = {
#   enable = true;
#   host = "127.0.0.1";
#   port = 8888;
#   openFirewall = false;
#   environmentFile = config.sops.templates.searxng_env.path;
#   limiter = true;
#   settings = { };
# };

let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    recursiveUpdate
    types
    ;

  cfg = config.mySystem.apps.searxng;
  yaml = pkgs.formats.yaml { };

  baseSettings = {
    general = {
      debug = false;
      enable_metrics = false;
    };

    server = {
      bind_address = cfg.host;
      inherit (cfg) port;
      secret_key = "$SEARXNG_SECRET";
      inherit (cfg) limiter;
      image_proxy = true;
    };

    search.formats = [
      "html"
      "json"
    ];
  };
in
{
  options.mySystem.apps.searxng = {
    enable = mkEnableOption "SearXNG";

    host = mkOption {
      type = types.str;
      default = "127.0.0.1";
      description = "Address SearXNG binds to. Use 0.0.0.0 for LAN access.";
    };

    port = mkOption {
      type = types.port;
      default = 8888;
      description = "Port SearXNG listens on.";
    };

    openFirewall = mkOption {
      type = types.bool;
      default = false;
      description = "Open the SearXNG port in the firewall.";
    };

    environmentFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      description = "Environment file containing SEARXNG_SECRET for the SearXNG secret key.";
    };

    limiter = mkOption {
      type = types.bool;
      default = true;
      description = "Enable SearXNG rate limiting and bot protection with a local Valkey instance.";
    };

    settings = mkOption {
      inherit (yaml) type;
      default = { };
      description = "Extra SearXNG settings, merged over the defaults.";
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.environmentFile != null;
        message = "mySystem.apps.searxng requires environmentFile with SEARXNG_SECRET.";
      }
    ];

    # Native NixOS SearXNG module. It keeps the built-in HTTP server for
    # LAN/local use (configureUwsgi is unnecessary here) and uses a local
    # Valkey instance for the limiter.
    services.searx = {
      enable = true;
      inherit (cfg) environmentFile openFirewall;
      redisCreateLocally = cfg.limiter;
      settings = recursiveUpdate baseSettings cfg.settings;
    };

    # A sops-rendered environmentFile must exist before SearXNG reads it.
    systemd.services.searx-init = {
      after = [ "sops-install-secrets.service" ];
      wants = [ "sops-install-secrets.service" ];
    };

    systemd.services.searx = {
      after = [ "sops-install-secrets.service" ];
      wants = [ "sops-install-secrets.service" ];
    };
  };
}
