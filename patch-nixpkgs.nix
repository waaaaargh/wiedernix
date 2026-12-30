# Shared logic for flake.nix and default.nix: apply our patches to an upstream
# nixpkgs source tree and expose the result.
{
  # Upstream nixpkgs source (a path, or a flake input).
  nixpkgs,
  # Source info used for `lib.trivial.version` etc. (flake input attributes).
  sourceInfo ? { },
  patches ? [
    ./nixpkgs-x86_64-darwin.patch
    ./nixpkgs-x86_64-darwin-platforms.patch
    ./nixpkgs-x86_64-darwin-treewide.patch
    ./nixpkgs-x86_64-darwin-core.patch
    ./nixpkgs-x86_64-darwin-tests.patch
  ],
}:

let
  lib = import "${nixpkgs}/lib";

  # Upstream no longer ships these, but we need them to get a working shell
  # and `patch` on x86_64-darwin *before* we have a patched nixpkgs.
  # Keep in sync with pkgs/stdenv/darwin/bootstrap-files/x86_64-apple-darwin.nix
  # as added by the patch.
  x86_64-darwin-bootstrapFiles = {
    bootstrapTools = import <nix/fetchurl.nix> {
      url = "http://tarballs.nixos.org/stdenv/x86_64-apple-darwin/d8657587c0c1ce2191b4b489299c386b5b7148c6/bootstrap-tools.tar.xz";
      hash = "sha256-gtkeaUaV8ZXY8JxEkyd7ZeB75MESpsBPjaux0B2c0lE=";
    };
    unpack = import <nix/fetchurl.nix> {
      url = "http://tarballs.nixos.org/stdenv/x86_64-apple-darwin/d8657587c0c1ce2191b4b489299c386b5b7148c6/unpack.nar.xz";
      hash = "sha256-vgfZGKo6I565ORLZ/AGKh6SUpgLhgaanFuhYk897+zw=";
      name = "unpack";
      unpack = true;
    };
  };

  commonImpureHostDeps = [
    "/bin/sh"
    "/usr/lib/libSystem.B.dylib"
    "/usr/lib/system/libunc.dylib"
  ];

  # Identical to the stage0 derivation in pkgs/stdenv/darwin/default.nix, so it
  # is shared with (not duplicated by) the real stdenv bootstrap.
  x86_64-darwin-bootstrapTools =
    let
      inherit (x86_64-darwin-bootstrapFiles) unpack bootstrapTools;
    in
    derivation {
      system = "x86_64-darwin";
      name = "bootstrap-tools";
      builder = "${unpack}/bin/bash";
      args = [
        "${unpack}/bootstrap-tools-unpack.sh"
        bootstrapTools
      ];
      PATH = lib.makeBinPath [
        (placeholder "out")
        unpack
      ];
      __impureHostDeps = commonImpureHostDeps;
    };

  # Patched nixpkgs source, built on `buildSystem`.
  patchedSourceFor =
    buildSystem:
    if buildSystem == "x86_64-darwin" then
      derivation {
        system = "x86_64-darwin";
        name = "source";
        builder = "${x86_64-darwin-bootstrapTools}/bin/bash";
        args = [
          "-e"
          (builtins.toFile "apply-patches.sh" ''
            cp -R "$src" "$out"
            chmod -R u+w "$out"
            cd "$out"
            for p in $patches; do
              echo "applying patch $p"
              patch -p1 --no-backup-if-mismatch < "$p"
            done
          '')
        ];
        PATH = "${x86_64-darwin-bootstrapTools}/bin";
        src = nixpkgs;
        inherit patches;
        __impureHostDeps = commonImpureHostDeps;
      }
    else
      (import nixpkgs { system = buildSystem; }).applyPatches {
        name = "source";
        src = nixpkgs;
        inherit patches;
      };

  # The patched tree's own flake outputs, evaluated with a synthetic `self`.
  patchedFlakeFor =
    buildSystem:
    let
      src = patchedSourceFor buildSystem;
      outputs = (import "${src}/flake.nix").outputs { self = result; };
      result =
        outputs
        // sourceInfo
        // {
          outPath = src;
          inherit outputs;
          _type = "flake";
        };
    in
    result;

  # Drop-in for `import nixpkgs { ... }`.
  importNixpkgs =
    args:
    let
      systemOf = s: (lib.systems.elaborate s).system;
      localSystem = systemOf (args.localSystem or args.system or builtins.currentSystem);
      crossSystem = if args.crossSystem or null == null then localSystem else systemOf args.crossSystem;
      needsPatch = builtins.elem "x86_64-darwin" [
        localSystem
        crossSystem
      ];
    in
    import (if needsPatch then patchedSourceFor localSystem else nixpkgs) args;
in
{
  inherit patchedSourceFor patchedFlakeFor importNixpkgs;
}
