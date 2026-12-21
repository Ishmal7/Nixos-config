{
  description = "bench mini flake";
  outputs =
    _:
    let
      pkgs = import <nixpkgs> { };
      host =
        name:
        import <nixpkgs/nixos> {
          system = "x86_64-linux";
          configuration = {
            imports = [ ./hosts/${name}.nix ];
            nixpkgs.pkgs = pkgs;
          };
        };
    in
    {
      nixosConfigurations.gamma = host "gamma";
    };
}
