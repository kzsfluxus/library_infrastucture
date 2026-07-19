# Belső Nix binary cache – a CI ide tolja a build eredményeket,
# a 100+ kliens innen húz. nix-serve + nginx.
{ config, lib, pkgs, ... }:

{
  services.nix-serve = {
    enable = true;
    port = 5000;
    secretKeyFile = config.sops.secrets."nix-cache/signing-key".path;
  };

  sops.secrets."nix-cache/signing-key" = {
    sopsFile = ../secrets/nix-cache.yaml;
  };

  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    virtualHosts."dc-nixcache01.${config.library.domain}" = {
      locations."/" = {
        proxyPass = "http://127.0.0.1:5000";
        extraConfig = ''
          # NAR fájlok cache-elése a nginx-ben is – gyorsabb tömeges deploy.
          proxy_cache_valid 200 30d;
        '';
      };
    };
  };

  networking.firewall.allowedTCPPorts = [ 80 ];
}
