{ ... }:

{
  # Each entry is one complete app. Single-file apps are ./<name>.nix; a
  # multi-service bundle like media/ keeps its internals and its own
  # mySystem.media.enable gate, and is listed here as one app.
  imports = [
    ./adguard.nix
    ./audiobookshelf.nix
    ./forgejo.nix
    ./homepage.nix
    ./lubelogger.nix
    ./media
    ./ntfy.nix
    ./romm.nix
    ./searxng.nix
    ./tandoor.nix
    ./seerr.nix
  ];
}
