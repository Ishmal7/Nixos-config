{ pkgs }:
pkgs.stdenv.mkDerivation {
  pname = "bench-data";
  version = "1.0";
  src = ./data;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/bench-data"
    for f in *.txt; do
      cp "$f" "$out/share/bench-data/$f"
    done
    (
      cd "$out/share/bench-data"
      for f in *.txt; do
        printf '%s %s\n' "$f" "$(wc -c < "$f" | tr -d ' ')"
      done | sort > index.txt
    )
    runHook postInstall
  '';
}
