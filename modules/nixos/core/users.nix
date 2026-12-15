{ config, lib, ... }:
let
  inherit (lib) mkOption types;
  cfg = config.mySystem;
in
{
  options.mySystem = {
    users = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "james" ];
      description = "Users from users/<name>/ present on this host. Each user module gates itself on this list.";
    };
    primaryUser = mkOption {
      type = types.nullOr types.str;
      default = if cfg.users == [ ] then null else lib.head cfg.users;
      defaultText = lib.literalMD "first entry of `mySystem.users`";
      description = "User that host-level features (NAS ownership, etc.) default to.";
    };
  };

  config.assertions = map (u: {
    assertion = config.users.users ? ${u};
    message = "mySystem.users lists \"${u}\", but users/${u}/default.nix does not define users.users.${u}.";
  }) cfg.users;
}
