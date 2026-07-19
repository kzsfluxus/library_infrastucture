# library.* opciók – a fiók-metaadatok típusos átadása a moduloknak.
{ lib, ... }:

{
  options.library = {
    domain = lib.mkOption {
      type = lib.types.str;
      default = "library.local";
      description = "Belső DNS domain.";
    };

    realm = lib.mkOption {
      type = lib.types.str;
      default = "LIBRARY.LOCAL";
      description = "Kerberos realm (FreeIPA).";
    };

    hubEndpoint = lib.mkOption {
      type = lib.types.str;
      default = "vpn.library.example.org:51820";
      description = "A központi WireGuard hub publikus végpontja.";
    };

    branch = lib.mkOption {
      type = lib.types.nullOr (lib.types.submodule {
        options = {
          id = lib.mkOption { type = lib.types.ints.between 1 254; };
          name = lib.mkOption { type = lib.types.str; };
          subnet = lib.mkOption { type = lib.types.str; };
          routerIp = lib.mkOption { type = lib.types.str; };
          publicTerminals = lib.mkOption { type = lib.types.int; };
          staffWorkstations = lib.mkOption { type = lib.types.int; };
          wgPublicKey = lib.mkOption { type = lib.types.str; };
        };
      });
      default = null;
      description = "A gépet befogadó fiókkönyvtár adatai (null = központi gép).";
    };

    machineIndex = lib.mkOption {
      type = lib.types.int;
      default = 1;
      description = "A gép sorszáma a fiókon belül (hostname és IP képzéshez).";
    };
  };
}
