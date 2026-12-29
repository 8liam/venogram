# Naming servers

Question: can Venogram turn a remote address into something readable without anything leaving the Mac? Labels as in DATA.md. Counts only, no addresses recorded.

## Recommended policy

Use local facts and a bundled table. Do no lookups at all. In this order:

1. Loopback: "This Mac", plus the local process that owns the other end.
2. Private and link-local ranges: "Your network".
3. `100.64.0.0/10` and `fd7a:115c:a1e0::/48`: "Private overlay or carrier network". Tailscale uses these, but the first range is also used by carriers, so do not name Tailscale.
4. Bundled table of ranges that providers publish: "Amazon AWS network", always with the word "network" and with the IP beside it.
5. Otherwise the bare IP and port.

A range label says whose network the address is in. It does not say which service it is. An app talking to its own server on AWS reads as "Amazon AWS network", and that is the true statement. Never shorten it to "Amazon".

Leave reverse DNS out, including as a setting. The numbers below show it costs privacy and gives almost nothing.

Host names such as `api.example.com` are not available to an app in our position. The README should say so.

## Sources tested

| Source | Result | Use |
|---|---|---|
| NetworkStatistics framework, no entitlement | 257 flows, 0 with a name or domain key. VERIFIED | no |
| Domain data inside the kernel | exists, but [xnu `ntstat.c`](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/net/ntstat.c) says these extensions "are subject to unconditional privilege check". SOURCED, from a public source older than the running kernel | no |
| `nettop` columns | no domain column in its column list. VERIFIED | no |
| `nettop` without `-n` | 7 of 311 rows had a name. It appears to do its own reverse lookups (ASSUMED) | no, always pass `-n` |
| `dscacheutil -cachedump` | "Unable to get details from the cache node". VERIFIED | no |
| `dns-sd -O` (dump `mDNSResponder` state) | "Client must be running as root". VERIFIED | no |
| Unified log | readable on this admin account, but names are masked: 0 plain domains in a 20 s window with 111 `mDNSResponder` lines. VERIFIED | no |
| The process's own arguments | 0 of 11 processes with public flows had a host-like word in their arguments. VERIFIED. Arguments can also hold tokens | no, do not read them |
| Reverse DNS | below | no |
| Published provider ranges | below | yes |
| Peer process for loopback | 56 of 56 found. VERIFIED | yes |

Not tried, because they break a rule: packet capture for TLS names (needs root), connecting to the server to read its certificate (sends traffic to it), a WHOIS or GeoIP service (third party).

## How often each source gives a name

### Live connections

8 samples of the test Mac's own-user connections, 86 distinct flows. VERIFIED. The machine was mostly idle, so this is a small sample.

| Kind | Flows | Label under the policy |
|---|---|---|
| Loopback | 53 | local process name |
| Private or link-local | 13 | "Your network" |
| Public | 20 (8 distinct addresses) | see below |

| For the 8 public addresses | Named |
|---|---|
| Published range table | 8 |
| Reverse DNS, any answer | 3 |
| Reverse DNS, an answer that names the service | 0 |
| Only an IP left, with the table | 0 |

### Wider sample

112 well-known public host names were resolved once and the first address of each was tested. This is a synthetic set of popular services, not the person's traffic. VERIFIED.

| Source | Hosts out of 112 |
|---|---|
| Range table gives a network | 82 (73%) |
| Reverse DNS gives any name | 44 (39%) |
| Reverse DNS name in the same domain as the host | 4 (4%) |
| Reverse DNS name in some other domain | 40 (36%) |
| Only a bare IP under the recommended policy | 30 (27%) |

Tell users to expect a bare IP for about a quarter of popular services. The live figure of 0 is too small a sample to promise. Meta, Akamai, Netflix, Dropbox and Wikimedia are the visible gaps: no published list was found or looked for in depth.

## Why not reverse DNS

- It leaves the Mac. Each lookup tells the configured resolver, often an ISP, employer or public DNS service, which addresses the person's apps are talking to and when. That breaks "everything stays on the Mac", even though the resolver is the person's own choice.
- It named the actual service 4% of the time. Most answers are machine names such as a content network's host, which look like a finding and are not one.
- It is slow. In the wide sample with 16 parallel lookups the median was 1.6 s, the 90th percentile 27 s and the worst 27.6 s. On the live sample, 3 ms median and 192 ms worst.

## The range table

`spikes/data/ranges.py` downloads each list once, on a developer's Mac, and writes `ranges.tsv`. VERIFIED: 8,981 rows, 273,266 bytes. The app must not refresh it over the network. Ship updates with new versions and show the table's date in settings.

| Provider | Published list |
|---|---|
| Amazon AWS, CloudFront | https://ip-ranges.amazonaws.com/ip-ranges.json |
| Google | https://www.gstatic.com/ipranges/goog.json |
| Google Cloud | https://www.gstatic.com/ipranges/cloud.json |
| Cloudflare | https://www.cloudflare.com/ips-v4 and `/ips-v6` |
| Microsoft Azure | https://www.microsoft.com/en-us/download/details.aspx?id=56519 |
| Microsoft 365 | https://endpoints.office.com/endpoints/worldwide |
| GitHub | https://api.github.com/meta |
| Fastly | https://api.fastly.com/public-ip-list |
| Oracle Cloud | https://docs.oracle.com/en-us/iaas/tools/public_ip_ranges.json |
| DigitalOcean | https://digitalocean.com/geo/google.csv |
| Linode (Akamai) | https://geoip.linode.com/ |
| Telegram | https://core.telegram.org/resources/cidr.txt |
| Anthropic | https://docs.anthropic.com/en/api/ip-addresses |
| Apple | `17.0.0.0/8`, https://support.apple.com/en-us/101555 |

Rows are `cidr<TAB>label`. The longest matching prefix wins. Two sorted arrays, one per IP version, with a binary search are enough for 9,000 rows (design choice, not benchmarked). Refuse a range wider than /8 for IPv4 or /16 for IPv6 at build time, so a bad list cannot label everything.

The licence terms of each list for redistribution were not checked. While the repo is private this is a small matter. Check them before any public release.

## Wording

| Case | Text |
|---|---|
| Loopback | This Mac, then the process name |
| Private | Your network, then the IP |
| In a published range | Amazon AWS network, then the IP |
| Not known | the IP alone |
| Hover on a network label | "This address is in a range Amazon publishes. Venogram cannot see which service it is." |
