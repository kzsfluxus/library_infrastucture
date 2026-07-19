# Prometheus + Grafana + Loki + Alertmanager
{ ... }:
{
  imports = [
    ./vm-hardware.nix
    ../../servers/monitoring.nix
  ];
  networking.hostName = "dc-monitoring01";
  networking.domain = "library.local";
}
