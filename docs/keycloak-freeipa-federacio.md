# SSO lánc: FreeIPA -> Keycloak -> webes alkalmazások

Cél: egy felhasználó = egy jelszó. Linux belépés Kerberosszal (FreeIPA),
webes belépés (Koha OPAC, Nextcloud, Grafana) Keycloakon át, amely a
usereket a FreeIPA LDAP-ból federálja.

## 1. Keycloak realm + LDAP federáció

Admin konzol (https://sso.library.local) -> realm: `library` ->
User Federation -> LDAP:

| Mező | Érték |
| --- | --- |
| Vendor | Red Hat Directory Server |
| Connection URL | ldaps://dc-freeipa01.library.local |
| Users DN | cn=users,cn=accounts,dc=library,dc=local |
| Bind DN | uid=keycloak-svc,cn=users,cn=accounts,dc=library,dc=local |
| Edit mode | READ_ONLY |

A service accountot a FreeIPA-ban hozd létre (`ipa user-add keycloak-svc`),
jelszava sops titokként tárolandó.

Kerberos SSO-hoz (staff gépeken jelszó nélküli webes belépés): a federáció
Kerberos fülén `Allow Kerberos authentication`, keytab a FreeIPA-ból:
`ipa-getkeytab -p HTTP/sso.library.local -k /etc/krb5-keycloak.keytab`.

## 2. Kliensek a realmben

| Client ID | Protokoll | Használó |
| --- | --- | --- |
| nextcloud | OIDC | Nextcloud user_oidc app |
| grafana | OIDC | Grafana (servers/monitoring.nix már erre van kötve) |
| koha-opac | OIDC | Koha OPAC (Koha 22.11+ beépített OIDC támogatás) |

## 3. Nextcloud oldal

```bash
occ app:enable user_oidc
occ user_oidc:provider keycloak \
  --clientid=nextcloud --clientsecret=<sops-ból> \
  --discoveryuri=https://sso.library.local/realms/library/.well-known/openid-configuration
```

## 4. Koha oldal

Staff UI: marad a normál belépés (vagy LDAP közvetlenül a FreeIPA-ra —
egyszerűbb, a könyvtárosok IPA-jelszavukkal lépnek be).
OPAC olvasói belépés: az olvasók NEM FreeIPA userek — ők a Koha saját
adatbázisában élnek. A Keycloak-integráció itt opcionális; alapesetben
az OPAC a Koha borrower-jelszavakat használja.
