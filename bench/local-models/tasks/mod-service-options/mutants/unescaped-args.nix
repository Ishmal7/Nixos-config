{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.helloDaemon;
in
{
  options.services.helloDaemon = {
    enable = lib.mkEnableOption "hello daemon";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.hello;
      description = "pkg";
    };
    listenAddress = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "addr";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "port";
    };
    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "args";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.hello-daemon = {
      description = "Hello daemon";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      serviceConfig = {
        Restart = "on-failure";
        DynamicUser = true;
        ExecStart = "${lib.getExe cfg.package} --listen ${cfg.listenAddress}:${toString cfg.port} ${lib.concatStringsSep " " cfg.extraArgs}";
      };
    };
  };
}
