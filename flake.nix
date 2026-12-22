{
  description = "Nixpkgs 26.11 with x86_64-darwin support restored";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/release-26.11";
    # Last release that supports x86_64-darwin; only used to apply the patch.
    nixpkgs-darwin.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
  };

  outputs =
    { nixpkgs, nixpkgs-darwin, ... }:
    let
      inherit (nixpkgs) lib;

      forAllSystems = lib.genAttrs [
        "x86_64-darwin"
        "x86_64-linux"
      ];

      # Unpatched 26.11 cannot build a stdenv on x86_64-darwin, so the
      # patching itself is done with 26.05.
      patchedNixpkgs =
        system:
        let
          pkgs = import nixpkgs-darwin {
            inherit system;
            config.allowDeprecatedx86_64Darwin = true;
          };
        in
        pkgs.applyPatches {
          name = "nixpkgs-patched";
          src = nixpkgs;
          patches = [ ./nixpkgs-x86_64-darwin.patch ];
        };
    in
    {
      inherit lib;

      legacyPackages = forAllSystems (
        system:
        import (patchedNixpkgs system) {
          inherit system;
          config = {
            allowUnsupportedSystem = true;
            allowDeprecatedx86_64Darwin = "force";
          };
        }
      );
    };
}
