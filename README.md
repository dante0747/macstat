<h1 align="center">macstat</h1>

<p align="center">
  A colorful, at-a-glance performance and health report for your Mac, right in the terminal.
</p>

<p align="center">
  <a href="https://github.com/dante0747/macstat/actions/workflows/ci.yml"><img src="https://github.com/dante0747/macstat/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/macOS-Apple%20silicon%20%7C%20Intel-lightgrey.svg" alt="macOS on Apple silicon and Intel">
</p>

<p align="center">
  <img src="docs/screenshot.svg" width="720" alt="macstat report showing CPU, memory, GPU, storage, network, power, top processes and a health summary">
</p>

## Install

With [Homebrew](https://brew.sh):

```sh
brew install dante0747/tap/macstat
```

Or download the single script and run it:

```sh
curl -fsSLO https://raw.githubusercontent.com/dante0747/macstat/main/macstat
chmod +x macstat
./macstat
```

## Usage

```sh
macstat                 # one-shot report
macstat -w              # live dashboard, refreshed every 3 seconds (q to quit)
macstat -w 10           # ...or every 10 seconds
macstat -c              # colorful output (the same as --theme vivid)
macstat --theme calm    # pick a color theme (see below)
macstat --themes        # preview every theme
macstat --no-color      # plain text, e.g. for logs (NO_COLOR=1 works too)
macstat --color | less -R
```

### Themes

By default macstat sticks to your terminal's own colors: its normal text color, a dimmed shade of it for the less important parts, and its yellow and red only for warnings and problems. So it fits whatever color scheme you use, dark or light. For more color, run `macstat -c`, or pick a theme:

| Theme | Look |
| --- | --- |
| `terminal` (default) | Your terminal's own colors, as described above. |
| `calm` | Muted greys with one soft-blue accent. Amber and red show up only when something needs a look. |
| `vivid` (`-c`) | The colorful look: gradient bars and a different color for every section. |
| `mono` | Shades of grey only. The ✓ ▲ ✗ marks and bold text carry the meaning. |
| `light` | Like `calm`, with darker colors for terminals with a white or light background. |

<p align="center">
  <img src="docs/themes.svg" width="720" alt="Preview of the terminal, calm, vivid, mono and light themes">
</p>

To keep a theme, set it in your shell profile (`~/.zshrc`):

```sh
export MACSTAT_THEME=mono
```

`--theme` on the command line wins over `MACSTAT_THEME`.

## What it shows

| Section | Details |
| --- | --- |
| **Header** | Computer name, model, chip, RAM, macOS version, uptime |
| **CPU** | Usage over the last second (user / system), load average, process and thread counts, core clusters on Apple silicon |
| **Memory** | Where every byte of RAM goes, in parts that add up to the total, each with a one-line explanation; plus memory pressure and swap (see below) |
| **GPU** | Model, core count, live utilization and GPU memory in use |
| **Storage** | Every mounted volume with free space, plus live disk throughput |
| **Network** | Active interface and IP, live download / upload speed, data transferred |
| **Power & Thermal** | Battery charge, time left, health, cycle count and temperature on laptops; thermal throttling on every Mac |
| **Top processes** | The five busiest processes by CPU next to the five largest by memory, and how much memory all processes use, yours and macOS's |
| **Health** | A checklist with an overall verdict (see below) |

### Understanding memory

macOS uses almost all of your RAM all the time, and that is a good thing: memory that is not needed for apps keeps recently used files cached. So "how much is used" depends on what you count. macstat uses the same definitions as Activity Monitor and shows every part, so the numbers always add up to your Mac's total memory:

```
Used  =  Apps  +  macOS (wired)  +  Compressed
Available  =  Cached files  +  Free
Used  +  Available  +  Reserved  =  total memory
```

| Part | What it is |
| --- | --- |
| **Apps** | Memory that apps asked for and are using right now: your apps and the background services that macOS runs. Activity Monitor calls it *App Memory*. |
| **macOS (wired)** | Memory the macOS kernel, drivers and graphics have locked in RAM. It can never be compressed or moved to disk. Activity Monitor calls it *Wired Memory*. |
| **Compressed** | Memory of idle apps that macOS has squeezed to make room, instead of writing it to disk. macstat also shows how much app memory it holds, so "10.7 GB, packs 32.0 GB" means 32 GB of app data fits in 10.7 GB of RAM. |
| **Cached files** | Copies of files that were read recently, kept so that opening them again is instant. macOS hands this memory to apps the moment they need it, so it counts as available, not used. |
| **Free** | Memory that is not used for anything. A small number here is normal: macOS fills spare memory with cached files. |
| **Reserved** | Memory the hardware and firmware keep for themselves before macOS starts, for example for the Secure Enclave and other built-in coprocessors. macOS never gets to use it. It is the difference between the RAM in your Mac and the parts above. |
| **Pressure** | How hard macOS has to work to find free memory. *Normal* is fine even when little memory is free; *elevated* or *critical* means apps are fighting for memory and things slow down. This, not the "used" figure, tells you whether you need more RAM. |
| **Swap** | App memory written to disk because RAM ran short. A little is harmless; gigabytes of it make a Mac slow. |

The *Top processes* box shows each process's memory the way Activity Monitor's *Memory* column does, and adds up all processes: the ones running under your account and the ones macOS runs as system services. Those per-process figures leave out memory that processes share with each other, so they are not meant to add up to *Apps*.

### Health checks

| Check | ▲ warning | ✗ problem |
| --- | --- | --- |
| CPU usage | 70% or more | 90% or more |
| Memory pressure | elevated | critical |
| Swap in use | over 2 GB | |
| Disk space (per volume) | 80% full | 90% full |
| Thermal state | warning logged | CPU throttled |
| Battery health | below 80% of design capacity | |
| Battery charge | | 15% or less while unplugged |
| Uptime | 30 days or more | |

## How it works

- **One file, no dependencies.** A single script for the `/bin/bash` that ships with every Mac. It reads built-in tools such as `top`, `vm_stat`, `sysctl`, `iostat`, `netstat`, `ioreg` and `pmset`.
- **No sudo, no network.** It never asks for a password and never connects to the internet.
- **Takes about two seconds.** CPU, disk and network rates are measured over a one-second window, with all the sampling done in parallel.

## Requirements

- macOS on Apple silicon or Intel. Tested on macOS 27 (Apple silicon) and on GitHub's macOS runners for both architectures.
- A terminal at least 80 columns wide with 256-color support: Terminal, iTerm2, Ghostty, WezTerm, Warp, VS Code and most others.

## Development

```sh
test/run.sh            # runs the report in several simulated setups and checks the output
shellcheck macstat     # lint
```

The tests put fake versions of `pmset`, `ioreg`, `sysctl`, `scutil` and `vm_stat` first on `PATH` (see [`test/fixtures`](test/fixtures)) to simulate a laptop with a worn battery, a Mac short on memory and an Intel Mac, so those code paths are covered on any machine.

## License

[MIT](LICENSE)
