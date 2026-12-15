# lib/mkHost.nix
{
  inputs,
  root,
}:

name:
{
  extraModules ? [ ],
}:

inputs.nixpkgs.lib.nixosSystem {
  # No specialArgs, and no `system`: hardware-configuration.nix already sets
  # nixpkgs.hostPlatform. Everything modules need comes through options/config.
  modules = [
    # Flake-provided modules are imported here, so no module needs `inputs`.
    inputs.sops-nix.nixosModules.sops
    inputs.home-manager.nixosModules.home-manager
    inputs.vpn-confinement.nixosModules.default # options only; inert until services.vpnConfinement.enable

    (root + "/modules/nixos")
    (root + "/users")
    (root + "/hosts/${name}")

    {
      networking.hostName = name;

      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        backupFileExtension = "backup";
        # Applied to every user's profile.
        sharedModules = [
          inputs.sops-nix.homeManagerModules.sops
          inputs.noctalia.homeModules.default
          (root + "/modules/home")
        ];
      };
    }
  ]
  ++ extraModules;
}
