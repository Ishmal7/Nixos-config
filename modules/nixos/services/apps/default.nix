{ ... }:

{
  # Each entry is one complete app. Single-file apps are ./<name>.nix; a
  # multi-service bundle like media/ keeps its internals and its own
  # mySystem.media.enable gate, and is listed here as one app.
  imports = [
    ./adguard.nix
    ./audiobookshelf.nix
    ./homepage.nix
    ./lubelogger.nix
    ./media
    ./ntfy.nix
    ./technitium.nix
    ./seerr.nix
  ];
}
