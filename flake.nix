{
  description = "My NixOS System and Home Manager Flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vpn-confinement = {
      url = "github:nix-forge/vpn-confinement";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      treefmt-nix,
      ...
    }@inputs:
    let
      # Extend the lib nixpkgs with custom helpers in ./lib/default
      inherit (nixpkgs) lib;

      # mkHost with inputs and libs already included
      mylib = import ./lib {
        inherit inputs lib;
        root = ./.;
      };

      systems = [ "x86_64-linux" ];
        eachSystem = lib.genAttrs systems;
        treefmtEval = eachSystem (
          system: treefmt-nix.lib.evalModule nixpkgs.legacyPackages.${system} ./treefmt.nix
      );

      nixosConfigurations = myLib.mkHosts ./hosts;
    in
    {
      inherit nixosConfigurations;

      formatter = eachSystem (system: treefmtEval.${system}.config.build.wrapper);

      checks = eachSystem (
        system:
        {
          formatting = treefmtEval.${system}.config.build.check self;
        }
        # Builds each host's toplevel. This is heavy (kernel, nvidia), so drop it
        # if `nix flake check` should stay quick; the phase gates below do the same by hand.
        // lib.mapAttrs' (name: cfg: lib.nameValuePair "host-${name}" cfg.config.system.build.toplevel) (
          lib.filterAttrs (_: cfg: cfg.pkgs.stdenv.hostPlatform.system == system) nixosConfigurations
        )
      );
    };
}


