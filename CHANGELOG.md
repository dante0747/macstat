# Changelog

## 1.1.0 — 2026-12-15

- By default the report now uses your terminal's own colors: its text color, dimmed for the less important parts, with yellow and red only for warnings and problems. It fits any color scheme, dark or light.
- `-c` / `--colorful` brings back the colorful look of 1.0.
- Color themes: `terminal` (the default), `calm`, `vivid` (the 1.0 look), `mono` and `light`. Pick one with `--theme NAME` or `MACSTAT_THEME`, and preview them all with `--themes`.
- The memory box now accounts for all of your RAM: apps, macOS (wired), compressed, cached files, free and reserved memory, grouped into used and available so the parts add up to the total. Every part has a one-line explanation.
- Compressed memory shows how much app memory it holds.
- The memory box no longer shows the kernel's "% available" figure, which did not match the other numbers.
- The top-processes box adds up the memory of all processes, yours and macOS's.
- Color output is about twice as fast.

## 1.0.0 — 2026-12-13

First release.

- One-shot report: CPU, memory, GPU, storage, network, power & thermal, top processes, and a health summary.
- Live dashboard with `-w [SECS]`; press `q` to quit.
- Plain output with `--no-color` or `NO_COLOR=1`; forced colors with `--color`.
- Works on Apple silicon and Intel Macs with the stock `/bin/bash`.
