{ config, lib, ... }:

let
  cfg = config.services.webRoot;
in
{
  options.services.webRoot = {
    enable = lib.mkEnableOption "web root config";
    hostName = lib.mkOption {
      type = lib.types.str;
      default = "example.local";
      description = "host";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "port";
    };
    environment = lib.mkOption {
      type = lib.types.enum [
        "dev"
        "staging"
        "prod"
      ];
      default = "dev";
      description = "env";
    };
    acmeEmail = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "email";
    };
    extraAllowedHosts = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "hosts";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.etc."webroot/config.json".text = builtins.toJSON {
      inherit (cfg)
        hostName
        port
        environment
        acmeEmail
        ;
      allowedHosts = cfg.extraAllowedHosts;
    };
  };
}
