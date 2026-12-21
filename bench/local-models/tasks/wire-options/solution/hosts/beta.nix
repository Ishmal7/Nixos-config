{ ... }:
{
  imports = [
    ../modules/base.nix
    ../modules/net.nix
  ];

  bench.hostName = "beta";
  bench.role = "client";
  services.net = {
    enable = true;
    bind = "0.0.0.0";
    ports = [
      8080
      8443
    ];
    allowPublic = true;
  };
}
