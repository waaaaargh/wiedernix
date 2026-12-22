# Makes `import nixpkgs { ... }` work when this flake is used in place of
# nixpkgs (flake inputs import the flake's own source tree), and lets the
# repository be used as a channel / NIX_PATH entry.
let
  lock = builtins.fromJSON (builtins.readFile ./flake.lock);
  locked = lock.nodes.${lock.nodes.root.inputs.nixpkgs}.locked;
  nixpkgs =
    assert locked.type == "github";
    builtins.fetchTarball {
      url = "https://github.com/${locked.owner}/${locked.repo}/archive/${locked.rev}.tar.gz";
      sha256 = locked.narHash;
    };
  wiedernix = import ./patch-nixpkgs.nix { inherit nixpkgs; };
in
args: wiedernix.importNixpkgs args
