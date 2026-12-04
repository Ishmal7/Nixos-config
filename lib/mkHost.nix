# lib/mkHost.nix
{
  inputs,
  lib,
  root,
}:

name:
{
  system ? "x86_64-linux",
  users,
}:

inputs.nixpkgs.lib.nixosSystem {
  inherit system;
  # Exposes flake inputs and the merged lib to every module; modules reference inputs.vpn-confinement through this.
  specialArgs = { inherit inputs lib; };

  modules = [
    inputs.sops-nix.nixosModules.sops
    inputs.home-manager.nixosModules.home-manager
    {
      networking.hostName = name;

      home-manager = {
        # Evaluate Home Manager against the system nixpkgs, so both profiles share one package set and one binary cache.
        useGlobalPkgs = true;
        # Install HM packages into the user profile instead of the system profile, so users can update without root.
        useUserPackages = true;
        # First activation renames colliding dotfiles to *.backup instead of aborting the switch.
        backupFileExtension = "backup";
        extraSpecialArgs = { inherit inputs; };
        # Each listed user gets users/<u>/home.nix, so per-host differences must live there or in osConfig.
        users = lib.genAttrs users (u: {
          imports = [ (root + "/users/${u}/home.nix") ];
        });
      };
    }
    (root + "/hosts/${name}/default.nix")
  ]
  # Second loop imports the system-side user module (uid, groups); home.nix above is Home Manager only.
  ++ map (u: root + "/users/${u}/default.nix") users;
}
