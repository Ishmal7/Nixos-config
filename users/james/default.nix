{ config, lib, ... }:

let
  name = "james";
in
{
  config = lib.mkIf (lib.elem name config.mySystem.users) {
    users.users.${name} = {
      isNormalUser = true;
      # Must match the CIFS uid in nas.nix and existing file ownership; changing it orphans the NAS files.
      uid = 1000;
      description = "James";
      # truenas-* groups are added by the NAS module, not here.
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
    };

    home-manager.users.${name}.imports = [ ./home.nix ];
  };
}
