{ lib, ... }:

let
  # Every directory under users/ is a host-independent user module.
  userDirs = lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./.);
in
{
  imports = lib.mapAttrsToList (name: _: ./. + "/${name}") userDirs;

  # Discovered users are active on every host by default. A host can narrow the
  # list, but it never needs to name accounts just to include them.
  mySystem.users = lib.mkDefault (lib.attrNames userDirs);
}
