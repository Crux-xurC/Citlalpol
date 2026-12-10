{
  description = "Citlalpol — the fake outside behind forbidden's door: declared exits only, every attempt recorded";

  inputs = {
    # The same nixpkgs revision as tezcatl's and Xipe Totec's flake.nix on purpose: Xipe Totec runs a
    # target's REPL under Citlalpol, and one pin keeps the three (and a target project that uses the
    # same pin) on the identical Elixir/OTP build. A contract test starts from this fixed environment.
    nixpkgs.url = "github:NixOS/nixpkgs/6201e203d09599479a3b3450ed24fa81537ebc4e";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      beamPackages = pkgs.beam.packages.erlang_27;

      # The sources and a launcher: no Hex packages. Its Elixir is named by CITLALPOL_ELIXIR, not put on
      # PATH, so a command `citl run` starts in the wall gets the caller's PATH. forbidden and zoozve are
      # the person's (on PATH: mict puts them there), as without Nix. Nothing is written under the store:
      # Citlalpol's own files are in the XDG directories (README, "Where things live").
      citlalpol = pkgs.stdenvNoCC.mkDerivation {
        pname = "citlalpol";
        version = "0.1.0";
        src = pkgs.lib.fileset.toSource {
          root = ./.;
          fileset = pkgs.lib.fileset.unions [ ./main.exs ./lib ./bin ];
        };
        nativeBuildInputs = [ pkgs.makeWrapper ];
        installPhase = ''
          mkdir -p $out/share/citlalpol $out/bin
          cp -r main.exs lib bin $out/share/citlalpol/
          makeWrapper $out/share/citlalpol/bin/citl $out/bin/citl \
            --set CITLALPOL_ELIXIR ${beamPackages.elixir}/bin/elixir \
            --set ELIXIR_ERL_OPTIONS "+fnu"
        '';
      };
    in
    {
      packages.${system} = {
        default = citlalpol;
        inherit citlalpol;
      };

      apps.${system}.default = {
        type = "app";
        program = "${citlalpol}/bin/citl";
      };

      devShells.${system}.default = pkgs.mkShell {
        buildInputs = [
          beamPackages.elixir
          beamPackages.erlang
          # test/run.sh: its pong server and JSON, and the client in the wall
          pkgs.python3
          pkgs.curl
        ];

        # forbidden (the wall) is the person's own: on PATH, or CITLALPOL_FORBIDDEN.
        shellHook = ''
          export CITLALPOL_DIR="$PWD"
          export ELIXIR_ERL_OPTIONS="+fnu"
          export PATH="$CITLALPOL_DIR/bin:$PATH"
          echo "Citlalpol dev shell: $(elixir --short-version 2>/dev/null) / OTP $(erl -noshell -eval 'io:put_chars(erlang:system_info(otp_release)), halt().')" >&2
        '';
      };
    };
}
