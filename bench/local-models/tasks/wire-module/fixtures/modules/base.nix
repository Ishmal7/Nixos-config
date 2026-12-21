{ lib, ... }:
{
  options.bench.hostName = lib.mkOption {
    type = lib.types.str;
    default = "unnamed";
    description = "Name of this host";
  };
  options.bench.role = lib.mkOption {
    type = lib.types.enum [
      "server"
      "client"
    ];
    default = "client";
    description = "Role of this host";
  };
}
