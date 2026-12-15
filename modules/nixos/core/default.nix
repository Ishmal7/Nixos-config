{ ... }:

{
  imports = [
    ./boot.nix
    ./locale.nix
    ./networking.nix
    ./fonts.nix
    ./packages.nix
    ./nix.nix
    ./sops.nix
    ./users.nix
  ];
}
