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
      # The patched source is a single store path shared by all outputs, so
      # it has to be built on one fixed system. Unpatched 26.11 cannot build
      # a stdenv on x86_64-darwin, so the patching is done with 26.05.
      patchSystem = "x86_64-darwin";

      patchedSrc =
        (import nixpkgs-darwin {
          system = patchSystem;
          config.allowDeprecatedx86_64Darwin = true;
        }).applyPatches
          {
            name = "nixpkgs-patched";
            src = nixpkgs;
            patches = [ ./nixpkgs-x86_64-darwin.patch ];
          };

      # Evaluate the patched flake.nix the way Nix would for a flake input:
      # `self` is its own outputs plus source info, with outPath pointing at
      # the patched tree. narHash is dropped since it describes the unpatched one.
      patched =
        let
          outputs = (import "${patchedSrc}/flake.nix").outputs { self = patched; };
        in
        outputs
        // removeAttrs nixpkgs.sourceInfo [ "narHash" ]
        // {
          _type = "flake";
          outPath = patchedSrc;
          inherit outputs;
          inputs = { };
        };
    in
    patched.outputs;
}
