# Belső binary cache használata – 100+ azonos kioszknál a csomagokat
# elég egyszer buildelni, a többi gép a cache-ből húzza.
# A cache szerver: hosts/dc/dc-nixcache01.nix (nix-serve + nginx).
{ config, ... }:

{
  nix.settings = {
    substituters = [
      "http://dc-nixcache01.${config.library.domain}"
      "https://cache.nixos.org"
    ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      # A saját kulcsot a scripts/init-cache-key.sh generálja:
      "library-cache-1:REPLACE_WITH_GENERATED_PUBLIC_KEY="
    ];
    # Ha a belső cache nem elérhető, ne blokkolja a buildet.
    fallback = true;
  };
}
