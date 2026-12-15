{
  inputs,
  lib,
  root,
}:

let
  mkHost = import ./mkHost.nix { inherit inputs root; };

  # Directories under `dir` that contain a default.nix.
  discover =
    dir:
    lib.filterAttrs (
      name: type: type == "directory" && builtins.pathExists (dir + "/${name}/default.nix")
    ) (builtins.readDir dir);
in
{
  inherit mkHost;
  mkHosts = dir: lib.mapAttrs (name: _: mkHost name { }) (discover dir);
}
