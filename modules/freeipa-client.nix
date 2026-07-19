# FreeIPA *kliens* integráció NixOS-en (SSSD + Kerberos).
#
# FONTOS: a FreeIPA szerver NEM NixOS-en fut – a nixpkgs csak a klienst
# csomagolja. A szerver AlmaLinux 9 VM-en él (dc-freeipa01/02),
# telepítése: docs/freeipa-szerver.md.
{ config, lib, pkgs, ... }:

{
  security.ipa = {
    enable = true;
    domain = config.library.domain;
    realm = config.library.realm;
    server = "dc-freeipa01.${config.library.domain}";
    basedn = "dc=library,dc=local";
    # A gép a domainbe egyszeri `ipa-client-install`-lal lép be,
    # utána a keytab a /etc/krb5.keytab-ban él (nem a store-ban!).
  };

  services.sssd.enable = true;

  # Home könyvtár automatikus létrehozása első belépéskor.
  security.pam.services.login.makeHomeDir = true;
  security.pam.services.sshd.makeHomeDir = true;
}
