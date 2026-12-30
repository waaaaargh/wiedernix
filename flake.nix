{
  description = "nixpkgs, with x86_64-darwin support restored";

  # Only applies to commands run on this flake directly; consumers using it
  # as their `nixpkgs` input must add the cache to their own Nix settings.
  nixConfig = {
    extra-substituters = [ "https://wiedernix.cachix.org" ];
    extra-trusted-public-keys = [
      "wiedernix.cachix.org-1:eKDNTFeb8FqOSnwPaUhCZpk1WsMxcsWzpro4kYMu7Vk="
    ];
  };

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { self, nixpkgs }:
    let
      wiedernix = import ./patch-nixpkgs.nix {
        inherit nixpkgs;
        inherit (nixpkgs) sourceInfo;
      };
    in
    # Everything upstream exposes (lib, nixosModules, checks, …) stays as is:
    # the patches only change evaluation results on x86_64-darwin.
    nixpkgs.outputs
    // {
      legacyPackages = nixpkgs.legacyPackages // {
        x86_64-darwin = (wiedernix.patchedFlakeFor "x86_64-darwin").legacyPackages.x86_64-darwin;
      };

      # Not part of upstream; handy for debugging (`nix build .#wiedernix.source`).
      wiedernix.source = wiedernix.patchedSourceFor "x86_64-darwin";
    };
}
