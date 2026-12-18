#users/mkUser.nix
{
  name,
  uid,
  home,
  description ? name,
  extraGroups ? [ ],
  authorizedKeys ? [ ],
}:
{ config, lib, ... }:
let
  #sets a per host hostmanager for users
  hostFile = ../hosts + "/${config.networking.hostName}/users/${name}.nix";
in
{
  config = lib.mkIf (lib.elem name config.mySystem.users) {
    users.users.${name} = {
      isNormalUser = true;
      inherit uid description extraGroups;
      openssh.authorizedKeys.keys = authorizedKeys;
    };

    home-manager.users.${name}.imports = [
      home
    ]
    ++ lib.optional (builtins.pathExists hostFile) hostFile;
  };
}
