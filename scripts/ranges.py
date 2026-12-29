#!/usr/bin/env python3
"""Build-time only: turn providers' own published IP lists into vitals/ranges.tsv (cidr<TAB>network label).
Run: python3 scripts/ranges.py          Needs the network once, on the developer's Mac. The app never fetches.
Label = who publishes the range, not who runs the service. More specific prefix wins at lookup."""
import datetime, ipaddress as I, json, re, collections, urllib.request, pathlib
def get(u): return urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "curl/8"}), timeout=60).read().decode()
J = lambda u: json.loads(get(u))
R = collections.defaultdict(set)
def add(label, cidr):
    try: R[label].add(I.ip_network(cidr.strip(), strict=False))
    except ValueError: pass
aws = J("https://ip-ranges.amazonaws.com/ip-ranges.json")
for k, f in (("prefixes", "ip_prefix"), ("ipv6_prefixes", "ipv6_prefix")):
    for p in aws[k]: add("Amazon CloudFront" if p["service"] == "CLOUDFRONT" else "Amazon AWS", p[f])
for u, l in (("goog", "Google"), ("cloud", "Google Cloud")):
    for p in J(f"https://www.gstatic.com/ipranges/{u}.json")["prefixes"]: add(l, p.get("ipv4Prefix") or p["ipv6Prefix"])
for v in "v4", "v6":
    for c in get(f"https://www.cloudflare.com/ips-{v}").split(): add("Cloudflare", c)
gh = J("https://api.github.com/meta")
for k in "web", "api", "git", "packages", "pages", "copilots", "hooks":
    for c in gh.get(k, []): add("GitHub", c)
fa = J("https://api.fastly.com/public-ip-list")
for c in fa["addresses"] + fa["ipv6_addresses"]: add("Fastly", c)
for r in J("https://docs.oracle.com/en-us/iaas/tools/public_ip_ranges.json")["regions"]:
    for c in r["cidrs"]: add("Oracle Cloud", c["cidr"])
for c in get("https://core.telegram.org/resources/cidr.txt").split(): add("Telegram", c)
for u, l in (("https://digitalocean.com/geo/google.csv", "DigitalOcean"), ("https://geoip.linode.com/", "Linode (Akamai)")):
    for c in get(u).splitlines(): add(l, c.split(",")[0])
page = get("https://www.microsoft.com/en-us/download/details.aspx?id=56519")
for v in J(re.search(r'https://download\.microsoft\.com/[^"]+ServiceTags_Public[^"]+json', page)[0])["values"]:
    for c in v["properties"]["addressPrefixes"]: add("Microsoft Azure", c)
for v in J("https://endpoints.office.com/endpoints/worldwide?clientrequestid=00000000-0000-4000-8000-000000000000"):
    for c in v.get("ips", []): add("Microsoft 365", c)
for c in "160.79.104.0/21", "2607:6bc0::/48": add("Anthropic", c)  # docs.anthropic.com/en/api/ip-addresses
add("Apple", "17.0.0.0/8")  # support.apple.com/en-us/101555
rows = []
for l, ns in sorted(R.items()):
    kept = [n for v in (4, 6) for n in I.collapse_addresses(x for x in ns if x.version == v)]
    print(f"{l}: {len(ns)} published, {len(kept)} after merging"); rows += [f"{n}\t{l}" for n in kept]
out = pathlib.Path(__file__).parent.parent / "vitals" / "ranges.tsv"
out.write_text("\n".join([f"# made {datetime.date.today()}"] + rows) + "\n")
print(f"total {len(rows)} rows, {out.stat().st_size} bytes")
