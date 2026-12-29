<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/brand/lockup-dark.svg">
  <img src="docs/brand/lockup-light.svg" alt="Venogram" width="420">
</picture>

**X-ray glasses for your Mac.**

[Get started](#get-started) · [What it can and cannot see](#what-it-can-and-cannot-see) · [How it works](#how-it-works) · [Design](docs/DESIGN.md) · [Research](docs/RESEARCH.md)

</div>

<img src="docs/evidence/lens-on-desktop.png" alt="Prototype: a round glass over a dark terminal window. Inside it, blue lines link an app icon to processes and files, and red lines run to four servers.">

<p align="center"><sub>A prototype of the lens over synthetic windows. The processes, files and servers in it are synthetic data.</sub></p>

> [!WARNING]
> **Venogram is being built. There is no app to run yet.**
> The lens and the data collection work as separate prototypes. This page describes the app they are being joined into.

Hold a key and the pointer will become a glass lens. Move it over an app's window and, inside the glass, the window will dissolve into what the app is doing. Let go and the desktop will be as it was.

The lens will show:

- **Processes.** The app and its helpers as a tree, pulsing with CPU use, with total CPU and memory.
- **Open files.** The files the app has open, lighting up as they appear.
- **Live connections.** A red vein to each server, with pulses for bytes sent and received.

## Get started

There is nothing to install yet. Build steps will go here once the app runs.

The target is Apple silicon Macs with macOS 26 or later. The prototypes have been tested on one Mac, with macOS 27.0.1.

## What it can and cannot see

In the prototypes, the lens, the hold key and the data needed no permission prompt and no administrator password.

| | Available | Not available |
|---|---|---|
| Your own processes | Process tree, CPU, memory, open files, connections | Files opened and closed between two checks |
| System processes | Name and parent, sometimes connections | CPU, memory and open files |
| Connections | Address, port and bytes in each direction | What is sent |
| Servers | A network name, such as "Cloudflare network", or a bare address | The service behind the address |

- **It shows where an app connects, never what it sends.** It does not read traffic.
- **It misses short events.** The data comes from repeated checks, so a file or connection that comes and goes between two of them may not appear.
- **System processes share little.** macOS withholds most of their details from ordinary apps.
- **Many servers have no exact name.** Names will come from a table on your Mac of address ranges that providers publish. In a test of 112 popular services, it named the network for 82. The rest would show as a bare address.
- **It uses private parts of macOS.** The glass effect and some of the process data rely on them, and a macOS update may change or remove them.

Venogram is designed to keep everything on your Mac, with no account, server or usage data. It will not look addresses up online, because that would reveal which servers your apps use.

## How it works

1. **The key.** The app waits for you to hold right Option. It does not see which other keys you press.
2. **The window.** macOS reports which window is under the pointer and which process owns it.
3. **The glass.** A private macOS layer bends and tints the live window. macOS draws it, so the app never reads the pixels on your screen.
4. **The data.** The system library `libproc` gives processes, files and some connections. Apple's `nettop` tool adds byte counts and the connections `libproc` cannot see.
5. **The veins.** Metal draws the processes, files and connections inside the glass.

Each step has been tested in a prototype, the key only with simulated presses. [`docs/RESEARCH.md`](docs/RESEARCH.md) has the results and what is still untested, and [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) has the plan for the code.

## Development

Venogram is written in [Blood](https://github.com/anomalyco/blood), at the version pinned in [`blood.lock`](blood.lock). You need an Apple silicon Mac and Xcode or its Command Line Tools.

From a clone of this repository, download the compiler into `.tools/` and check its SHA-256:

```sh
export BLOOD=$(scripts/setup.sh)
```

[`spikes/README.md`](spikes/README.md) explains how to run the prototypes.

| Path | Contents |
|---|---|
| [`docs/HANDOVER.md`](docs/HANDOVER.md) | Build brief and task list |
| [`docs/DESIGN.md`](docs/DESIGN.md) | Sizes, colours, motion and wording |
| [`docs/PROGRESS.md`](docs/PROGRESS.md) | Current state |
| [`docs/brand/`](docs/brand/) | Logo files |
| [`spikes/`](spikes/) | Prototypes |

## Licence

Venogram is [MIT licensed](LICENSE).
