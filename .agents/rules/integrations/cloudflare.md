# Cloudflare DNS

Cloudflare hosts authoritative DNS for **fnord.net** and **oneill.net** (free
tier). All records are managed by OpenTofu except DDNS and Kubernetes ingress
records (see below).

## OpenTofu Management

Provider: `cloudflare/cloudflare` v5 (`opentofu/main.tf`). Uses **account-level
resources** — the v5 provider replaced user-level resources with account-level
equivalents (`cloudflare_account_token`, etc.).

API token stored in 1Password as `cloudflare-opentofu` (`opentofu/secrets.tf`).

Zone and record definitions:

- `opentofu/modules/dns/fnord.tf` — fnord.net zone and records
- `opentofu/modules/dns/oneill.tf` — oneill.net zone, records, redirect rules
- `opentofu/locals.tf` — infrastructure host definitions (shared with UniFi
  DHCP)
- `opentofu/pifire.tf` — smoker.oneill.net, from the Pi's Tailscale addresses

Scoped API tokens for services are minted by OpenTofu and stored in 1Password:

- `cloudflare-ddns` — DNS Write for both zones (`opentofu/cloudflare-ddns.tf`)
- `cloudflare-dns-write` — DNS Write for oneill.net
  (`opentofu/cloudflare-dns-write.tf`), used by external-dns, cert-manager and
  acme-sh
- `cloudflare-pages-deploy` — Pages Write (`opentofu/cloudflare-pages.tf`)

## Kubernetes Ingress DNS (k.oneill.net)

Kubernetes services are exposed under `k.oneill.net` (a subdomain of
oneill.net). Records are managed by **external-dns**
(`kubernetes/external-dns/`) using the Cloudflare provider and the
`cloudflare-dns-write` API token pulled from 1Password via External Secrets.

A single `*.k.oneill.net` record set points every name at Traefik: an A record
and, since Traefik's Service is dual-stack, an AAAA record. It comes from the
hostname annotation on the Traefik Service (`kubernetes/traefik/values.yaml`),
so it follows Traefik's load balancer IP. External-dns reads only Services
(`sources: [service]`); Ingresses get no per-host records and need no DNS
change. This keeps the free-plan zone well under its 200-record limit.

A LoadBalancer Service that is not behind Traefik needs an
`external-dns.kubernetes.io/hostname` annotation. Its explicit record takes
precedence over the wildcard.

External-dns uses the TXT registry: each record it owns has an ownership TXT
record named `extdns-<type>-<name>`, for example `extdns-a-wildcard` and
`extdns-aaaa-wildcard` for the wildcard, with the default owner ID `default`.
Never change `txtPrefix` or `--txt-wildcard-replacement`, and never set
`txtOwnerId`; doing so orphans every existing record. External-dns ignores
records without an ownership TXT record, so a record created by hand under
`k.oneill.net` is never updated or deleted by it.

## Cert-Manager DNS-01 Solver

Cert-manager (`kubernetes/cert-manager/`) uses Cloudflare DNS-01 challenges for
Let's Encrypt certificate issuance. The ClusterIssuer
(`kubernetes/cert-manager/letsencrypt.yaml`) references the
`cloudflare-dns-write` API token for DNS record manipulation.

## k.oneill.net Wildcard Certificate

Traefik serves one `*.k.oneill.net` certificate for every Ingress. The
Certificate (`kubernetes/traefik/certificate.yaml`) is the default certificate
of Traefik's default `TLSStore` (`tlsStore` in
`kubernetes/traefik/values.yaml`), and the `websecure` entry point enables TLS
on every route.

The default `TLSOption` sets `sniStrict`, so Traefik refuses any TLS handshake
whose server name no loaded certificate covers, including connections by IP. A
host must therefore be one level under `k.oneill.net` or have its own
certificate. Strict SNI ignores the default certificate, so the `TLSStore` also
lists the wildcard under `certificates`.

An Ingress keeps a `tls` entry listing its hosts, so Homepage links to it over
https, but sets no `secretName` and no `cert-manager.io/cluster-issuer`
annotation. Traefik prefers any loaded certificate whose SAN matches the host
exactly, so a per-host certificate on one Ingress overrides the wildcard for
that name.

The Authentik embedded outpost generates its own Ingress for the proxy
providers. Its `kubernetes_ingress_secret_name` is empty and
`kubernetes_ingress_annotations` is `{}`
(`kubernetes/scripts/templates/outpost.tf.j2`), so that Ingress also has no
`tls` section and uses the wildcard.

## DDNS

`favonia/cloudflare-ddns` runs in Kubernetes (`kubernetes/cloudflare-ddns/`).
Updates `luser.fnord.net` and `luser.oneill.net` with the current public IPv4
address and luser's IPv6 address. The pod detects its node's IPv6 address, so
each domain sets `hostid6=::74:161` to keep the detected prefix and use luser's
host bits.

It also keeps Plex's public hostname, under `k.oneill.net`, pointed at the
current public IPv4 address, through `IP4_DOMAINS`. The name is deliberately not
in this repo: it lives in the `public-hostname` field of the `plex` item in
1Password and reaches the pod through External Secrets. Its explicit A record
takes precedence over the `*.k.oneill.net` wildcard.

The deployment uses the `cloudflare-ddns` API token (DNS Write, both zones)
pulled from 1Password via External Secrets.

## DMARC

Both zones publish a `_dmarc` record from OpenTofu. Cloudflare DMARC Management
(Email > DMARC Management in the dashboard) collects the aggregate reports. When
it was enabled it added its own `rua` address to each record and set the TTL to
Auto; the OpenTofu resources copy both. Keep that `rua` address when changing
the policy, or the reports stop.

## ESPHome Device DNS

ESPHome devices get Cloudflare A records on the oneill.net zone. These are
generated by `scripts/gen-esphome-hosts` from ESPHome YAML configs and managed
in `opentofu/esphome-hosts.tf`. See `.agents/rules/esphome/static-ips.md` for
the full workflow.
