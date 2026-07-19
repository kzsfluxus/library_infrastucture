# Nextcloud – intézményi dokumentummegosztás és együttműködés.
# Belépés: Keycloak SSO (OIDC) + FreeIPA userek.
{ config, lib, pkgs, ... }:

let
  domain = config.library.domain;
in
{
  imports = [ ../modules/backup.nix ];

  services.nextcloud = {
    enable = true;
    package = pkgs.nextcloud29;
    hostName = "cloud.${domain}";
    https = true;
    maxUploadSize = "2G";

    config = {
      adminuser = "ncadmin";
      adminpassFile = config.sops.secrets."nextcloud/admin-password".path;
      dbtype = "pgsql";
      dbhost = "/run/postgresql";
      dbname = "nextcloud";
    };

    database.createLocally = true;

    settings = {
      default_phone_region = "HU";
      default_locale = "hu_HU";
      # Nextcloud adatok külön ZFS dataseten (lásd koncepció storage fejezet):
      # a Proxmox VM-be data/nextcloud kerül becsatolva /var/lib/nextcloud-ként.
      trusted_proxies = [ "127.0.0.1" ];
    };

    extraApps = {
      inherit (config.services.nextcloud.package.packages.apps)
        calendar contacts groupfolders;
      # OIDC belépés Keycloakon át: user_oidc app – első indítás után
      # az occ paranccsal konfigurálandó, lásd docs/keycloak-freeipa-federacio.md
    };
    extraAppsEnable = true;
  };

  sops.secrets."nextcloud/admin-password" = {
    sopsFile = ../secrets/nextcloud.yaml;
    owner = "nextcloud";
  };

  services.nginx.virtualHosts."cloud.${domain}" = {
    forceSSL = true;
    sslCertificate = "/var/lib/tls/cloud.crt";
    sslCertificateKey = config.sops.secrets."tls/cloud-key".path;
  };
  sops.secrets."tls/cloud-key".sopsFile = ../secrets/nextcloud.yaml;

  networking.firewall.allowedTCPPorts = [ 80 443 ];

  library.backupJobs.nextcloud-db = {
    paths = [ "/var/backup/nextcloud" ];
    preHook = ''
      mkdir -p /var/backup/nextcloud
      ${config.services.postgresql.package}/bin/pg_dump -U postgres nextcloud \
        > /var/backup/nextcloud/nextcloud_$(date +%F).sql
      ls -1t /var/backup/nextcloud/nextcloud_*.sql | tail -n +4 | xargs -r rm
    '';
  };
  library.backupJobs.nextcloud-data = {
    # A fájlok ZFS snapshotból is mennek (sanoid a Proxmox hoszton),
    # a Borg az offsite-képes második réteg.
    paths = [ "/var/lib/nextcloud/data" ];
  };
}
