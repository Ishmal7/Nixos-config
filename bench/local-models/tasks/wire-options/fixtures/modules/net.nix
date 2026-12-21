{ config, lib, ... }:
let
  cfg = config.services.net;
in
{
  options.services.net = {
    enable = lib.mkEnableOption "net config";
    bind = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Bind address";
    };
    ports = lib.mkOption {
      type = lib.types.listOf lib.types.port;
      default = [ ];
      description = "Listening ports";
    };
    allowPublic = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether a public bind address is intentional";
    };
  };
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !cfg.allowPublic || cfg.bind != "127.0.0.1";
        message = "services.net.allowPublic requires a non-loopback bind address";
      }
    ];
    environment.etc."net/endpoints.json".text = builtins.toJSON {
      inherit (cfg) bind ports;
    };
  };
}
