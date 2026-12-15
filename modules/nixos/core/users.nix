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
    # NAS and other feature modules may create users.users.<u> just to add
    # groups, so existence is not enough: require a real account definition.
    assertion =
      (config.users.users.${u}.isNormalUser or false) || (config.users.users.${u}.isSystemUser or false);
    message = "mySystem.users lists \"${u}\", but no users/${u}/default.nix declares a normal or system account for it.";
  }) cfg.users;
}
