{
  description = "bend-json: JSON in Bend (aeson): values, aeson's text of them read back, shapes describing a type and its codec; laws proved";

  inputs = {
    # the pinned Bend (2.0.39, with BendTT for --verdict), as mugen-app's
    bend-frp.url = "github:hhefesto/bend-frp";
    nixpkgs.follows = "bend-frp/nixpkgs";
    # Shape.bend reads a UTCTime with bend-time's tm.zt.read
    bend-time = { url = "github:hhefesto/bend-time"; inputs.bend-frp.follows = "bend-frp"; };
  };

  outputs = inputs@{ self, nixpkgs, bend-frp, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      lib = pkgs.lib;
      bend = bend-frp.packages.${system}.bend;
      # the libraries this one imports (../bend-NAME/), put beside it
      deps = [ "time" ];
      modules = [ "Json" "Codec" "Real" "Int" "Aeson" "Shape" "Double" "Doc" ];
      # what the hub's package holds beside hub/Package.bend and the LICENSE
      # (not Shape yet: it imports ../bend-time/, which the hub's package
      # would have to carry beside it)
      hubFiles = lib.remove "Shape" modules ++ [ "PROOF" "PROPOSED" ];
      # modules over foreign (C) effects: the check names those defs, and
      # nothing else may fail
      foreign = [ ];
      # run `script` in a writable copy of the source, its libraries beside it
      inSource = name: tools: script:
        pkgs.runCommand "bend-json-${name}" { nativeBuildInputs = [ bend ] ++ tools; } ''
          export HOME=$TMPDIR BEND_NO_TELEMETRY=1
          mkdir w
          cp -r ${self} w/bend-json
          ${lib.concatMapStrings (x: "cp -r ${inputs."bend-${x}"} w/bend-${x}\n") deps}
          chmod -R u+w w
          cd w/bend-json
          ${script}
          touch $out
        '';
    in {
      # the source, to put beside a Bend program as bend-json/
      packages.${system} = {
      default = pkgs.runCommand "bend-json" { } ''
        cp -r ${self} $out
        chmod u+w $out
        rm -f $out/flake.nix $out/flake.lock
      '';
      # the package for the Bend hub, as `bend Package.bend --publish
      # hhefesto-json@VERSION` takes it: hub/Package.bend (it imports every
      # module) beside the modules, their laws and proofs, and the LICENSE
      hub = pkgs.runCommand "bend-json-hub" { } ''
        mkdir $out
        cp ${self}/hub/Package.bend ${self}/LICENSE $out/
        cp ${lib.concatMapStringsSep " " (f: "${self}/${f}.bend") hubFiles} $out/
      '';
      };

      checks.${system} = {
        # the hub's package checks as it will be published, alone (an empty
        # BEND_LIB): its entry and all it imports, under --verdict; and it
        # holds those files and no others
        hub = pkgs.runCommand "bend-json-hub-check" { nativeBuildInputs = [ bend ]; } ''
          export HOME=$TMPDIR BEND_NO_TELEMETRY=1 BEND_LIB=$TMPDIR/lib
          mkdir $BEND_LIB
          cp -r ${self.packages.${system}.hub} w
          chmod -R u+w w
          cd w
          bend Package.bend --verdict 2>&1 | tee ../log
          grep -qx 'ALL PROOFS CHECK' ../log
          find . -type f | sort | tee ../files
          test "$(wc -l < ../files)" = ${toString (2 + builtins.length hubFiles)}
          cp ../log $out
        '';
        # its laws, proved, rechecked by the BendTT kernel
        proofs = inSource "proofs" [ ] ''
          bend PROOF.bend --verdict 2>&1 | tee proof.log
          grep -qx 'ALL PROOFS CHECK' proof.log
        '';
        # each mistake in probe/mutants/ caught by the laws
        mutants = inSource "mutants" [ pkgs.bash pkgs.patch ] ''
          bash ./mutants.sh
        '';
        # Codec's aeson's words against the Haskell backend's (probe/words.expected)
        words = inSource "words" [ pkgs.clang pkgs.diffutils ] ''
          bend probe/Words.bend -o words
          ./words > got
          diff probe/words.expected got
        '';
        # aeson's own bytes (docxty's Haskell backend's answers, made-up
        # patients, control characters), read and written back the same
        aeson = inSource "aeson" [ pkgs.clang ] ''
          bend probe/Aeson.bend -o aeson
          ./aeson probe/aeson/*.json | tee out
          ! grep -v '^same ' out
        '';
        # Double.bend against GHC's Double (probe/double.expected, written by
        # probe/double-oracle.hs): + - * /, cos, sin, showFFloat, read; run
        # by Bend and in node, the same
        double = inSource "double" [ pkgs.nodejs pkgs.diffutils ] ''
          bend probe/Double.bend | grep -v '^$' > got
          diff probe/double.expected got
          bend probe/Double.bend -o double.mjs
          node --stack-size=256 -e 'import(process.argv[1]).then((m) => console.log(m.default.report()))' "$PWD/double.mjs" | grep -v '^$' > got.js
          diff probe/double.expected got.js
        '';
        # Doc.bend: its cases worked by hand from JsonDoc.hs, in Bend's run
        # and in node
        doc = inSource "doc" [ pkgs.clang pkgs.nodejs ] ''
          bend probe/Doc.bend | tee out
          test "$(grep -o 'ok   ' out | wc -l)" = 26
          ! grep -q FAIL out
          bend probe/Doc.bend -o doc.mjs
          node -e 'import(process.argv[1]).then((m) => console.log(m.default.main()))' "$PWD/doc.mjs" | tee out.js
          test "$(grep -c '^ok   ' out.js)" = 26
        '';
        # js.aeson: aeson's encode of what it decodes (numbers as its
        # Scientific, keys by name)
        encode = inSource "encode" [ ] ''
          bend probe/Encode.bend | grep -v '^$' | tee out
          ! grep -v '^same ' out
        '';
        # js.show (the loop) against js.show.spec, and a 14.6 MB list, in node
        # (probe/show-browser.sh: the same in WebKit and Chromium, by hand)
        show = inSource "show" [ pkgs.nodejs ] ''
          bend Json.bend -o json.mjs
          node probe/show.mjs ./json.mjs
        '';
        modules = inSource "modules" [ ] (lib.concatMapStrings (m: ''
          echo "== ${m}"
          bend ${m}.bend --check-only 2>&1 | tee m.log
          grep -q 'ALL PROOFS CHECK' m.log
        '') modules + lib.concatMapStrings (m: ''
          echo "== ${m} (foreign effects)"
          bend ${m}.bend --check-only 2>&1 | tee m.log || true
          grep -q '^defs that depend on foreign effects: ' m.log
          ! grep -v -e '^SOME PROOFS FAIL$' -e '^Error: [0-9]* defs\? rel[a-z]* on unsafe or foreign code:$' \
            -e '^defs that depend on foreign effects: ' m.log
        '') foreign);
      };
    };
}
