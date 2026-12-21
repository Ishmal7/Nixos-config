{
  module,
  extra ? { },
  pkgs ? import <nixpkgs> { },
}:
(import <nixpkgs/nixos> {
  system = "x86_64-linux";
  configuration = {
    imports = [
      module
      extra
    ];
    nixpkgs.pkgs = pkgs;
  };
})
