# Similar products

SOURCED means the linked page was read on 2026-12-30. None of these products was installed or run, so every claim about them is what their own page says unless marked otherwise.

## Summary

No product was found that shows an app's processes, files and connections inside a lens held over its window. Three searches is not proof that none exists. The nearest are ProcessSpy, which identifies the process behind a clicked window, and NetMute, which uses the name "App X-Ray" for a privacy grade.

Everything else is a table, a map or a menu bar panel: you leave your app, open theirs and look yours up. Venogram starts from the window you are looking at.

## Products

| Product | What it does | What Venogram does differently |
|---|---|---|
| [Little Snitch 7](https://www.obdev.at/products/littlesnitch/index.html) | Firewall and network monitor. Alerts, rules, data volumes, server locations, a "Track the Trackers" view. SOURCED | No blocking, no rules, no alerts. Adds processes and files. Nothing to approve |
| [LuLu](https://objective-see.org/products/lulu.html) | Free open-source firewall for unknown outgoing connections. Its page says setup needs manual approval of a system extension and network filter. SOURCED | Works on first launch with no approval |
| [Netiquette](https://objective-see.org/products/netiquette.html) | Free network monitor from the same author. Sockets grouped by process, with state and bytes. SOURCED | Same class of facts, shown on the window instead of in a list |
| [Radio Silence](https://radiosilenceapp.com/) | Paid firewall ($9) and live connection list. Says it finds helper apps, daemons and XPC services. SOURCED | Also shows helpers, and says why each is counted |
| [Sloth](https://sveinbjorn.org/sloth) | Free. All open files and sockets for all processes, built on `lsof`. SOURCED | One app at a time. Sees Apple-stack connections that `lsof` misses (VERIFIED in DATA.md) |
| [Activity Monitor](https://support.apple.com/guide/activity-monitor/welcome/mac) | Built in. CPU, memory, energy, disk and network per process. SOURCED | No table. Shows the connections, not only totals |
| [ProcessSpy](https://process-spy.app/identify-process-with-mouse-click) | Task manager. Click any window to jump to its process, free. A Connections tab. SOURCED | Closest interaction. It is a click that opens a table. Ours is hold, look, release |
| [NetMute App X-Ray](https://www.netmute.com/features/app-xray) | Grades apps A+ to F by share of tracker connections. SOURCED | No grade and no judgement. Avoid "App X-Ray" as a feature name |
| [Stats](https://github.com/exelban/stats) | Free open-source system monitor in the menu bar. SOURCED | Per app, on demand, nothing always on screen |
| [iStat Menus 7](https://bjango.com/mac/istatmenus/) | Paid menu bar monitor for CPU, GPU, memory, disks, network and sensors. SOURCED | As above |
| [NetworkMonitor](https://github.com/kevinabouhanna/NetworkMonitor) | Newer, open source. Live speed in the menu bar, data per app and a firewall. SOURCED | As above |
| [Firewally](https://www.zdnet.com/home-and-office/networking/firewally-mac-tool-monitor-app-traffic/) | Free App Store app for per-app traffic and blocking, per ZDNET. SOURCED | No blocking |
| [bandwhich](https://github.com/imsnif/bandwhich) | Terminal tool. Bandwidth by process, connection and host. Uses `lsof` on macOS, resolves host names, and is in passive maintenance. SOURCED | No packet capture, no root, no lookups |
| [Sniffnet](https://github.com/GyulyVGC/sniffnet) | Cross-platform traffic monitor. SOURCED | Per app window, not per network interface |

## What to take from this

1. The interaction is the product. Everyone has the facts; nobody was found putting them on the window. Spend the effort on the hold, the dissolve and the release.
2. Ask for nothing. Firewalls need a system extension. A first run with no prompt is a real difference, and a line for the README.
3. Do not compete on blocking, history or alerts. Little Snitch has more than 20 years in that (SOURCED, its page).
4. Stay neutral. Several rivals sell suspicion: "phoning home", grades, "trackers". Venogram states facts, which is also an honesty rule in the brief.
5. Be open about names. Firewalls that filter traffic can show host names (ASSUMED). Venogram mostly shows a network or an IP. Say so before a reviewer does.
6. Connections made through Apple's networking stack are invisible to `lsof`, so tools built on it miss them on macOS 27. Showing them is an accuracy gain. Do not name rivals in marketing for this, since none was tested.

## Not covered

Prices and versions change, so check them before quoting. Egron, another open-source firewall, turned up in a search but its page refused the request and was not read.
