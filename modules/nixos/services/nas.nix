{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib)
    mkEnableOption
    mkOption
    mkIf
    types
    ;
  cfg = config.mySystem.nas;

  # Best practice flags: prevents NixOS from hanging on boot if the NAS is offline.
  automountOpts = "x-systemd.automount,noauto,x-systemd.idle-timeout=60,x-systemd.device-timeout=5s,x-systemd.mount-timeout=5s";

  mountOptions =
    group:
    [
      automountOpts
      "credentials=${config.sops.secrets.truenas_smb.path}"
      "gid=${toString group.gid}"
      # Group members can read and write; everyone else has no access.
      "file_mode=0660"
      "dir_mode=0770"
    ]
    # uid only decides how files look on the client; omit it to leave them root-owned.
    ++ lib.optional (cfg.owner != null) "uid=${toString config.users.users.${cfg.owner}.uid}";
in
{
  options.mySystem.nas = {
    enable = mkEnableOption "TrueNAS CIFS mounts";

    server = mkOption {
      type = types.str;
      default = config.mySystem.lan.nas;
      description = "TrueNAS address.";
    };

    owner = mkOption {
      type = types.nullOr types.str;
      default = config.mySystem.primaryUser;
      description = "User whose uid owns files on the mounts (default: primary user).";
    };

    members = mkOption {
      type = types.listOf types.str;
      default = config.mySystem.users;
      description = "Users added to the truenas-* groups, which grant read/write on the mounts.";
    };
  };

  config = mkIf cfg.enable {

    environment.systemPackages = [ pkgs.cifs-utils ];

    assertions = [
      {
        assertion = cfg.owner == null || config.users.users.${cfg.owner}.uid != null;
        message = "mySystem.nas.owner needs an explicit uid on users.users.${toString cfg.owner}.";
      }
    ];

    # Declared next to its only consumer; the file path is fixed by this repo, the values by sops.
    sops.secrets.truenas_smb = {
      sopsFile = ../../../secrets/hosts/common/truenas.yaml;
      mode = "0600";
    };

    # Each mount has its own group so access can be granted independently.
    users.groups = {
      truenas-personal.gid = 3000;
      truenas-media.gid = 3001;
    };

    users.users = lib.genAttrs cfg.members (_: {
      extraGroups = [
        "truenas-personal"
        "truenas-media"
      ];
    });

    fileSystems."/mnt/truenas/personal" = {
      device = "//${cfg.server}/personal_data";
      fsType = "cifs";
      options = mountOptions config.users.groups.truenas-personal;
    };

    # Same share the media stack writes to; transmission and shelfmark run as truenas-media for this reason.
    fileSystems."/mnt/truenas/media" = {
      device = "//${cfg.server}/Media";
      fsType = "cifs";
      options = mountOptions config.users.groups.truenas-media;
    };
  };
}
