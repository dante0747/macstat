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
macstat --no-color      # plain text, e.g. for logs (NO_COLOR=1 works too)
macstat --color | less -R
```

## What it shows

| Section | Details |
| --- | --- |
| **Header** | Computer name, model, chip, RAM, macOS version, uptime |
| **CPU** | Usage over the last second (user / system), load average, process and thread counts, core clusters on Apple silicon |
| **Memory** | One bar split like Activity Monitor: app, wired, compressed and cached memory, plus memory pressure and swap |
| **GPU** | Model, core count, live utilization and GPU memory in use |
| **Storage** | Every mounted volume with free space, plus live disk throughput |
| **Network** | Active interface and IP, live download / upload speed, data transferred |
| **Power & Thermal** | Battery charge, time left, health, cycle count and temperature on laptops; thermal throttling on every Mac |
| **Top processes** | The five busiest processes by CPU next to the five largest by memory |
| **Health** | A checklist with an overall verdict (see below) |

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

The tests put fake versions of `pmset`, `ioreg`, `sysctl` and `scutil` first on `PATH` (see [`test/fixtures`](test/fixtures)) to simulate a laptop with a worn battery and an Intel Mac, so those code paths are covered on any machine.

## License

[MIT](LICENSE)
