# Keycloak SSO – webes hitelesítés (OIDC/SAML) Koha OPAC, Nextcloud,
# Grafana és admin felületek számára. User-forrás: FreeIPA LDAP federáció
# (beállítása: docs/keycloak-freeipa-federacio.md).
{ config, lib, pkgs, ... }:

let
  domain = config.library.domain;
in
{
  imports = [ ../modules/backup.nix ];

  services.postgresql = {
    enable = true;
    ensureDatabases = [ "keycloak" ];
    ensureUsers = [{
      name = "keycloak";
      ensureDBOwnership = true;
    }];
  };

  services.keycloak = {
    enable = true;
    settings = {
      hostname = "sso.${domain}";
      http-port = 8080;
      proxy-headers = "xforwarded";
      http-enabled = true;   # TLS a nginx-en terminál
    };
    database = {
      type = "postgresql";
      createLocally = false;
      host = "/run/postgresql";
      name = "keycloak";
      username = "keycloak";
      passwordFile = config.sops.secrets."keycloak/db-password".path;
    };
  };

  sops.secrets."keycloak/db-password" = {
    sopsFile = ../secrets/keycloak.yaml;
    owner = "keycloak";
  };

  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    virtualHosts."sso.${domain}" = {
      forceSSL = true;
      sslCertificate = "/var/lib/tls/sso.crt";
      sslCertificateKey = config.sops.secrets."tls/sso-key".path;
      locations."/".proxyPass = "http://127.0.0.1:8080";
    };
  };
  sops.secrets."tls/sso-key".sopsFile = ../secrets/keycloak.yaml;

  networking.firewall.allowedTCPPorts = [ 80 443 ];

  library.backupJobs.keycloak-db = {
    paths = [ "/var/backup/keycloak" ];
    preHook = ''
      mkdir -p /var/backup/keycloak
      ${config.services.postgresql.package}/bin/pg_dump -U postgres keycloak \
        > /var/backup/keycloak/keycloak_$(date +%F).sql
      ls -1t /var/backup/keycloak/keycloak_*.sql | tail -n +4 | xargs -r rm
    '';
  };
}
