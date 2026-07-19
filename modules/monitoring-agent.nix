# Minden gépen futó megfigyelési ügynökök:
#   - node_exporter (Prometheus metrikák, :9100)
#   - promtail      (logok továbbítása a központi Loki felé)
{ config, lib, pkgs, ... }:

let
  lokiUrl = "http://dc-monitoring01.${config.library.domain}:3100/loki/api/v1/push";
in
{
  services.prometheus.exporters.node = {
    enable = true;
    port = 9100;
    enabledCollectors = [ "systemd" "processes" ];
  };

  services.promtail = {
    enable = true;
    configuration = {
      server = {
        http_listen_port = 9080;
        grpc_listen_port = 0;
      };
      positions.filename = "/var/lib/promtail/positions.yaml";
      clients = [{ url = lokiUrl; }];
      scrape_configs = [{
        job_name = "journal";
        journal = {
          max_age = "12h";
          labels = {
            job = "systemd-journal";
            host = config.networking.hostName;
          };
        };
        relabel_configs = [{
          source_labels = [ "__journal__systemd_unit" ];
          target_label = "unit";
        }];
      }];
    };
  };

  # A metrika-port csak a menedzsment/VPN hálózatról érhető el;
  # a tűzfal interface-szintű nyitását a vpn-spoke / szerver modulok végzik.
  networking.firewall.allowedTCPPorts = [ 9100 ];
}
