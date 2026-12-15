_:
{
  # Anchors formatting at the repo root so nix fmt works from any subdirectory.
  projectRootFile = "flake.nix";
  programs = {
    nixfmt.enable = true;
    deadnix.enable = true;
    statix.enable = true;
  };
}
