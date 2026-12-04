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
      lib = nixpkgs.lib // (import ./lib { lib = nixpkgs.lib; });

      # mkHost with inputs and libs already included
      mkHost = import ./lib/mkHost.nix {
        inherit inputs lib;
        root = ./.;
      };

      # Hosts are discovered from directories under hosts/ that contain default.nix, so adding a machine needs no flake edit.
      hosts = lib.filterAttrs (
        name: type: type == "directory" && builtins.pathExists ./hosts/${name}/default.nix
      ) (builtins.readDir ./hosts);

      # defaults for every host; an optional hosts/<name>/meta.nix can override them
      hostArgs =
        name:
        let
          metaFile = ./hosts/${name}/meta.nix;
        in
        # Every host defaults to james; hosts/<name>/meta.nix can override users without touching this file.
        { users = [ "james" ]; } // lib.optionalAttrs (builtins.pathExists metaFile) (import metaFile);

      systems = [ "x86_64-linux" ];
      eachSystem = nixpkgs.lib.genAttrs systems;
      treefmtEval = eachSystem (
        system: treefmt-nix.lib.evalModule nixpkgs.legacyPackages.${system} ./treefmt.nix
      );
    in
    {
      formatter = eachSystem (system: treefmtEval.${system}.config.build.wrapper);

      # Only formatting is checked. There is no per-host toplevel build, so a host can fail eval and still pass nix flake check.
      checks = eachSystem (system: {
        formatting = treefmtEval.${system}.config.build.check self;
      });

      # One nixosSystem per discovered host; hostArgs is evaluated per name so meta.nix stays host-local.
      nixosConfigurations = lib.mapAttrs (name: _: mkHost name (hostArgs name)) hosts;
    };
}
