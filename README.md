# wiedernix

This is a spite-driven project with the goal to make nix viable on x86_64-darwin viable for a few more years (hopefully!)

## Binary cache

Builds are pushed to [wiedernix.cachix.org](https://wiedernix.cachix.org).
Commands run on this flake directly offer to use it automatically (via `nixConfig`).
When using wiedernix as your `nixpkgs` input, add it to your own Nix settings, e.g. in nix-darwin:

```nix
nix.settings = {
  extra-substituters = [ "https://wiedernix.cachix.org" ];
  extra-trusted-public-keys = [ "wiedernix.cachix.org-1:eKDNTFeb8FqOSnwPaUhCZpk1WsMxcsWzpro4kYMu7Vk=" ];
};
```

or run `cachix use wiedernix`.
