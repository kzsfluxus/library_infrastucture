# Titkok

Minden fájl **sops-szal titkosítva** kerül ide (age kulcsokkal, lásd `.sops.yaml`).
Nyers titok SOHA nem kerülhet a repóba.

| Fájl | Tartalom | Ki fejtheti vissza |
| --- | --- | --- |
| `common.yaml` | borg passphrase | minden szerver |
| `vpn-hub.yaml` | hub WG privát kulcs | dc-vpnhub01 |
| `branchNN.yaml` | fiók WG privát kulcs | branchNN-router |
| `koha.yaml` | Koha DB jelszó, TLS kulcsok | dc-koha01 |
| `keycloak.yaml` | Keycloak DB jelszó, TLS | dc-keycloak01 |
| `nextcloud.yaml` | NC admin jelszó, TLS | dc-nextcloud01 |
| `monitoring.yaml` | SMTP jelszó, TLS | dc-monitoring01 |
| `nix-cache.yaml` | cache aláírókulcs | dc-nixcache01 |

Szerkesztés: `sops secrets/koha.yaml`
Új gép kulcsának felvétele után: `sops updatekeys secrets/*.yaml`
