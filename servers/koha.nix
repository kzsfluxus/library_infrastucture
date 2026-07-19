# Koha ILS szerver.
#
# FONTOS ELTÉRÉS A KONCEPCIÓ-DOKUMENTUMTÓL:
# A doksi `services.koha`-t mutat, de ilyen modul a nixpkgs-ben NEM létezik.
# A Koha upstream Debian-csomagként érkezik, ezért itt deklaratívan kezelt
# OCI konténerként futtatjuk (podman backend), a MariaDB pedig natív
# NixOS szolgáltatás a hoszton – így a DB backup/tuning a megszokott módon megy.
#
# Alternatíva: dedikált Debian VM a Proxmoxon a hivatalos koha-common
# csomaggal – ha a konténeres útvonal üzemeltetési szempontból idegen,
# lásd docs/koha-uzemeltetes.md összehasonlítását.
{ config, lib, pkgs, ... }:

let
  domain = config.library.domain;
in
{
  imports = [ ../modules/backup.nix ];

  # ---- MariaDB a hoszton ---------------------------------------------
  services.mysql = {
    enable = true;
    package = pkgs.mariadb;
    settings.mysqld = {
      # Koha ajánlott beállítások
      max_allowed_packet = "64M";
      innodb_buffer_pool_size = "2G";
      character-set-server = "utf8mb4";
      collation-server = "utf8mb4_unicode_ci";
    };
    ensureDatabases = [ "koha_library" ];
    # A koha user jelszavát a bootstrap script állítja be sops titokból
    # (declarative ensureUsers jelszót nem tud kezelni).
  };

  sops.secrets."koha/db-password" = {
    sopsFile = ../secrets/koha.yaml;
  };

  # ---- Koha konténer --------------------------------------------------
  virtualisation.oci-containers = {
    backend = "podman";
    containers.koha = {
      # Rögzített, felülvizsgált verzió – frissítés = commit + rebuild.
      image = "docker.io/koha/koha-docker:24.05";
      autoStart = true;
      ports = [
        "127.0.0.1:8080:8080"   # OPAC     (reverse proxy mögött)
        "127.0.0.1:8081:8081"   # Staff UI (reverse proxy mögött)
      ];
      environment = {
        KOHA_INSTANCE = "library";
        DB_HOST = "host.containers.internal";
        DB_NAME = "koha_library";
        DB_USER = "koha";
      };
      environmentFiles = [
        # DB_PASS=... – sops-ból rendereli a systemd unit alább.
        "/run/secrets-rendered/koha.env"
      ];
      volumes = [
        "/var/lib/koha:/var/lib/koha"
        "/etc/koha-site:/etc/koha/sites/library"
      ];
    };
  };

  # A titok env-fájllá renderelése a konténer indítása előtt.
  systemd.services.koha-env = {
    wantedBy = [ "podman-koha.service" ];
    before = [ "podman-koha.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      mkdir -p /run/secrets-rendered
      echo "DB_PASS=$(cat ${config.sops.secrets."koha/db-password".path})" \
        > /run/secrets-rendered/koha.env
      chmod 600 /run/secrets-rendered/koha.env
    '';
  };

  # ---- Reverse proxy: nginx + TLS ------------------------------------
  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;

    virtualHosts."opac.${domain}" = {
      forceSSL = true;
      sslCertificate = "/var/lib/tls/opac.crt";      # belső CA, lásd docs
      sslCertificateKey = config.sops.secrets."tls/opac-key".path;
      locations."/".proxyPass = "http://127.0.0.1:8080";
    };

    virtualHosts."koha-staff.${domain}" = {
      forceSSL = true;
      sslCertificate = "/var/lib/tls/koha-staff.crt";
      sslCertificateKey = config.sops.secrets."tls/koha-staff-key".path;
      locations."/".proxyPass = "http://127.0.0.1:8081";
      # Staff felület csak belső hálózatról.
      extraConfig = ''
        allow 10.0.0.0/22;
        allow 10.10.0.0/16;
        deny all;
      '';
    };
  };

  sops.secrets."tls/opac-key".sopsFile = ../secrets/koha.yaml;
  sops.secrets."tls/koha-staff-key".sopsFile = ../secrets/koha.yaml;

  networking.firewall.allowedTCPPorts = [ 80 443 ];

  # ---- Napi DB dump + Borg mentés ------------------------------------
  library.backupJobs.koha-db = {
    paths = [ "/var/backup/koha" ];
    preHook = ''
      mkdir -p /var/backup/koha
      ${pkgs.mariadb}/bin/mysqldump --single-transaction koha_library \
        > /var/backup/koha/koha_$(date +%F).sql
      # Csak az utolsó 3 dump marad helyben, a többi a Borg repóban él.
      ls -1t /var/backup/koha/koha_*.sql | tail -n +4 | xargs -r rm
    '';
  };
  library.backupJobs.koha-files = {
    paths = [ "/var/lib/koha" "/etc/koha-site" ];
  };
}
