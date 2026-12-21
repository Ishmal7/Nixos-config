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
      description = "Primary host name";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "Listen port";
    };
    environment = lib.mkOption {
      type = lib.types.enum [
        "dev"
        "staging"
        "prod"
      ];
      default = "dev";
      description = "Deployment environment";
    };
    acmeEmail = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "ACME contact email";
    };
    extraAllowedHosts = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Additional allowed hosts";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.environment != "prod" || cfg.acmeEmail != null;
        message = "services.webRoot.acmeEmail is required when environment is prod";
      }
    ];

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
