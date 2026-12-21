Write the host module `hosts/alpha.nix` for a small NixOS flake repository. Output only the complete contents of `hosts/alpha.nix` and nothing else.

The repository already contains these files:

`flake.nix`:
```nix
{
  description = "bench mini flake";
  outputs = { self }:
    let
      pkgs = import <nixpkgs> { };
      host = name: import <nixpkgs/nixos> {
        system = "x86_64-linux";
        configuration = {
          imports = [ ./hosts/${name}.nix ];
          nixpkgs.pkgs = pkgs;
        };
      };
    in
    {
      nixosConfigurations.alpha = host "alpha";
    };
}
```

`modules/base.nix`:
```nix
{ lib, ... }:
{
  options.bench.hostName = lib.mkOption {
    type = lib.types.str;
    default = "unnamed";
    description = "Name of this host";
  };
  options.bench.role = lib.mkOption {
    type = lib.types.enum [ "server" "client" ];
    default = "client";
    description = "Role of this host";
  };
}
```

`modules/hello.nix`:
```nix
{ config, lib, pkgs, ... }:
let
  cfg = config.services.hello;
in
{
  options.services.hello = {
    enable = lib.mkEnableOption "hello service";
    greeting = lib.mkOption {
      type = lib.types.str;
      default = "hello";
      description = "Greeting text";
    };
  };
  config = lib.mkIf cfg.enable {
    environment.etc."hello-greeting".text = cfg.greeting;
  };
}
```

Requirements for `hosts/alpha.nix`:
- It is a NixOS module (a function taking module arguments) that imports `../modules/base.nix` and `../modules/hello.nix`.
- It sets `bench.hostName = "alpha"`, `bench.role = "server"`, `services.hello.enable = true`, and `services.hello.greeting = "welcome alpha"`.
- It must evaluate cleanly when imported by `flake.nix`.
