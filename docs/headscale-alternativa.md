# Headscale: mikor váltsunk a kézi WireGuardról

A repó hub-and-spoke WireGuardja 40 fióknál még kézben tartható, mert a
peer-lista generált. Válts Headscale-re, ha:

- több fiók dupla-NAT / CGNAT mögött van és a kapcsolatok instabilak,
- roaming kliensek kellenek (laptopos munkatársak otthonról),
- fiók-fiók közvetlen forgalom kell (most minden a hubon megy át).

## Mi változna

- Új szerver: `dc-headscale01` (NixOS-en van modul: `services.headscale`).
- A fiók routereken a `modules/vpn-spoke.nix` helyett tailscale kliens
  (`services.tailscale` + `--login-server` a saját Headscale-re).
- A `lib/branches.nix` marad az igazságforrás (subnet route-ok
  meghirdetéséhez: `tailscale up --advertise-routes=10.10.N.0/24`).
- ACL-ek a Headscale-ben (JSON policy) — a zónahatárok (kioszk nem lát
  menedzsment zónát) itt is kikényszeríthetők, verziókezelten.

## Migrációs út

Fokozatos: a két rendszer párhuzamosan futhat. Fiókonként átállás,
a monitoring targetek nem változnak (a router IP-je marad 10.10.N.1,
a Headscale-ben ugyanezt az IP-t oszd ki).
