Write the host module `hosts/beta.nix` for a small NixOS flake repository. Output only the complete contents of `hosts/beta.nix` and nothing else.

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
      nixosConfigurations.beta = host "beta";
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

`modules/net.nix`:
```nix
{ config, lib, ... }:
let
  cfg = config.services.net;
in
{
  options.services.net = {
    enable = lib.mkEnableOption "net config";
    bind = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Bind address";
    };
    ports = lib.mkOption {
      type = lib.types.listOf lib.types.port;
      default = [ ];
      description = "Listening ports";
    };
    allowPublic = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether a public bind address is intentional";
    };
  };
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !cfg.allowPublic || cfg.bind != "127.0.0.1";
        message = "services.net.allowPublic requires a non-loopback bind address";
      }
    ];
    environment.etc."net/endpoints.json".text = builtins.toJSON {
      inherit (cfg) bind ports;
    };
  };
}
```

Requirements for `hosts/beta.nix`:
- It is a NixOS module that imports `../modules/base.nix` and `../modules/net.nix`.
- It sets `bench.hostName = "beta"` and `bench.role = "client"`.
- It enables `services.net`, binds it to `"0.0.0.0"`, listens on ports `8080` and `8443`, and sets the option needed so the module's assertion does not fail.
- The resulting host configuration must evaluate with no failed assertions.
