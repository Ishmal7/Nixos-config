{ ... }:
{
  imports = [
    ../modules/base.nix
    ../modules/hello.nix
  ];

  bench.hostName = "alpha";
  bench.role = "server";
  services.hello.enable = true;
  services.hello.greeting = "welcome alpha";
}
