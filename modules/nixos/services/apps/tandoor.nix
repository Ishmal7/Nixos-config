{ config, lib, ... }:

# Host settings
# mySystem.apps.tandoor = {
#   enable = true;
#   address = "127.0.0.1";
#   port = 8002;
#   openFirewall = false;
#   extraConfig = { };
# };

let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    optionals
    types
    ;
  cfg = config.mySystem.apps.tandoor;
  stateDir = "/var/lib/tandoor-recipes";
in

{
  options.mySystem.apps.tandoor = {
    enable = mkEnableOption "tandoor";

    address = mkOption {
      type = types.str;
      default = "127.0.0.1";
      description = "Address Tandoor listens on.";
    };

    port = mkOption {
      type = types.port;
      default = 8002;
      description = "Listening port for Tandoor.";
    };

    openFirewall = mkOption {
      type = types.bool;
      default = false;
      description = "Open the Tandoor port in the firewall.";
    };

    extraConfig = mkOption {
      type = types.attrs;
      default = { };
      description = "Extra options passed to Tandoor.";
    };
  };

  config = mkIf cfg.enable {
    sops.secrets.tandoor_secret_key = {
      sopsFile = ../../../../secrets/hosts/nuc/tandoor.yaml;
      mode = "0400";
      owner = "root";
    };

    sops.templates.tandoor_env = {
      content = ''
        SECRET_KEY=${config.sops.placeholder.tandoor_secret_key}
      '';
      mode = "0400";
      restartUnits = [ "tandoor-recipes.service" ];
    };

    services.tandoor-recipes = {
      enable = true;
      inherit (cfg) address port;
      extraConfig = {
        MEDIA_ROOT = "${stateDir}/media";
      }
      // cfg.extraConfig;
    };

    systemd.services.tandoor-recipes = {
      after = [ "sops-install-secrets.service" ];
      wants = [ "sops-install-secrets.service" ];
      serviceConfig.EnvironmentFile = config.sops.templates.tandoor_env.path;
    };

    networking.firewall.allowedTCPPorts = optionals cfg.openFirewall [ cfg.port ];
  };
}
