# Közös host-építő: minden gép ugyanazokat az alapmodulokat kapja
# (common, secrets, monitoring agent, binary cache), plusz a saját modulját.
{ nixpkgs, sops-nix, system }:

{ module, extraModules ? [ ] }:

nixpkgs.lib.nixosSystem {
  inherit system;
  modules = [
    sops-nix.nixosModules.sops
    ../modules/options.nix        # library.* opciók definíciója
    ../modules/common.nix
    ../modules/secrets.nix
    ../modules/monitoring-agent.nix
    ../modules/binary-cache.nix
    module
  ] ++ extraModules;
}
