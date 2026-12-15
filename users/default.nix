{ lib, ... }:

{
  imports = lib.mapAttrsToList (name: _: ./. + "/${name}") (
    lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./.)
  );
}
