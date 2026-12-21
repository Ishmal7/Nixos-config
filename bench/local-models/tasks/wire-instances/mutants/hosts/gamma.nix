{ ... }:
{
  imports = [
    ../modules/base.nix
    ../modules/worker.nix
  ];

  bench.hostName = "gamma";
  bench.role = "server";
  services.workers = {
    alpha = {
      enable = true;
      message = "alpha job";
      priority = 5;
    };
    beta = {
      enable = true;
      message = "beta-wrong";
    };
    disabled = {
      enable = false;
    };
  };
}
