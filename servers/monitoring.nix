# Központi monitoring: Prometheus + Grafana + Loki + Alertmanager.
# A scrape-célpontok NEM kézzel írtak: a szerverlista fix, a fiók routerek
# listája a lib/branches.nix-ből generálódik.
{ config, lib, pkgs, ... }:

let
  domain = config.library.domain;
  branches = import ../lib/branches.nix;

  serverTargets = map (h: "${h}.${domain}:9100") [
    "dc-koha01" "dc-keycloak01" "dc-nextcloud01"
    "dc-backup01" "dc-nixcache01" "dc-vpnhub01"
  ];

  branchRouterTargets = map
    (b: "10.10.${toString b.id}.1:9100")
    branches;
in
{
  # ---- Prometheus -----------------------------------------------------
  services.prometheus = {
    enable = true;
    port = 9090;
    retentionTime = "90d";

    scrapeConfigs = [
      {
        job_name = "servers";
        static_configs = [{ targets = serverTargets; }];
      }
      {
        job_name = "branch-routers";
        static_configs = [{ targets = branchRouterTargets; }];
      }
      # A kioszkokat nem egyenként scrape-eljük (100-150 gép, dinamikus);
      # a fiók router blackbox-módban pingeli őket – bővítés: blackbox_exporter.
    ];

    rules = [
      (builtins.toJSON {
        groups = [{
          name = "library-alerts";
          rules = [
            {
              alert = "HostDown";
              expr = "up == 0";
              for = "3m";
              labels.severity = "critical";
              annotations.summary = "{{ $labels.instance }} nem elérhető";
            }
            {
              alert = "DiskAlmostFull";
              expr = ''(node_filesystem_avail_bytes{fstype!~"tmpfs|overlay"} / node_filesystem_size_bytes) * 100 < 15'';
              for = "10m";
              labels.severity = "warning";
              annotations.summary = "{{ $labels.instance }}: kevesebb mint 15% szabad hely";
            }
            {
              alert = "BranchVpnDown";
              expr = ''up{job="branch-routers"} == 0'';
              for = "5m";
              labels.severity = "critical";
              annotations.summary = "Fiók VPN kapcsolat megszakadt: {{ $labels.instance }}";
            }
            {
              alert = "BorgBackupFailed";
              expr = ''time() - node_systemd_timer_last_trigger_seconds{name=~"borgbackup-job-.*"} > 172800'';
              for = "1h";
              labels.severity = "warning";
              annotations.summary = "Borg mentés 48 órája nem futott: {{ $labels.name }}";
            }
          ];
        }];
      })
    ];

    alertmanager = {
      enable = true;
      configuration = {
        route = {
          receiver = "email";
          group_by = [ "alertname" ];
          repeat_interval = "4h";
        };
        receivers = [{
          name = "email";
          email_configs = [{
            to = "uzemeltetes@library.example.org";
            from = "alertmanager@library.example.org";
            smarthost = "mail.library.example.org:587";
            auth_username = "alertmanager";
            auth_password_file = config.sops.secrets."alertmanager/smtp-password".path;
          }];
        }];
      };
    };
    alertmanagers = [{
      static_configs = [{ targets = [ "127.0.0.1:9093" ]; }];
    }];
  };

  sops.secrets."alertmanager/smtp-password" = {
    sopsFile = ../secrets/monitoring.yaml;
  };

  # ---- Grafana --------------------------------------------------------
  services.grafana = {
    enable = true;
    settings = {
      server = {
        http_addr = "127.0.0.1";
        http_port = 3000;
        domain = "monitoring.${domain}";
        root_url = "https://monitoring.${domain}";
      };
      # Belépés Keycloakon keresztül (OIDC) – nincs külön Grafana jelszó.
      "auth.generic_oauth" = {
        enabled = true;
        name = "Keycloak SSO";
        client_id = "grafana";
        auth_url = "https://sso.${domain}/realms/library/protocol/openid-connect/auth";
        token_url = "https://sso.${domain}/realms/library/protocol/openid-connect/token";
        api_url = "https://sso.${domain}/realms/library/protocol/openid-connect/userinfo";
      };
    };
    provision = {
      enable = true;
      datasources.settings.datasources = [
        {
          name = "Prometheus";
          type = "prometheus";
          url = "http://127.0.0.1:9090";
          isDefault = true;
        }
        {
          name = "Loki";
          type = "loki";
          url = "http://127.0.0.1:3100";
        }
      ];
    };
  };

  # ---- Loki + saját promtail -----------------------------------------
  services.loki = {
    enable = true;
    configuration = {
      auth_enabled = false;
      server.http_listen_port = 3100;
      common = {
        path_prefix = "/var/lib/loki";
        storage.filesystem = {
          chunks_directory = "/var/lib/loki/chunks";
          rules_directory = "/var/lib/loki/rules";
        };
        replication_factor = 1;
        ring.kvstore.store = "inmemory";
      };
      schema_config.configs = [{
        from = "2024-01-01";
        store = "tsdb";
        object_store = "filesystem";
        schema = "v13";
        index = { prefix = "index_"; period = "24h"; };
      }];
      limits_config.retention_period = "60d";
    };
  };

  # ---- Reverse proxy --------------------------------------------------
  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    virtualHosts."monitoring.${domain}" = {
      forceSSL = true;
      sslCertificate = "/var/lib/tls/monitoring.crt";
      sslCertificateKey = config.sops.secrets."tls/monitoring-key".path;
      locations."/".proxyPass = "http://127.0.0.1:3000";
    };
  };
  sops.secrets."tls/monitoring-key".sopsFile = ../secrets/monitoring.yaml;

  networking.firewall.allowedTCPPorts = [ 80 443 3100 ];
}
