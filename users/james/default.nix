{ ... }:

{
  users.users."james" = {
    isNormalUser = true;
    # Must match the CIFS uid in mount.nix and existing file ownership; changing it orphans the NAS files.
    uid = 1000;
    description = "James";
    # truenas-* groups are what grant access to the two CIFS mounts.
    extraGroups = [
      "networkmanager"
      "wheel"
      "truenas-personal"
      "truenas-media"
    ];
  };
}
