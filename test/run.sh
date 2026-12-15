#!/bin/bash
#
# Tests for macstat. Run from anywhere:  test/run.sh
#
# Each scenario runs the real script; the fixtures directories put fake
# versions of a few system commands first on PATH to simulate other Macs.

cd "$(dirname "$0")/.." || exit 1
export LC_ALL=en_US.UTF-8
unset MACSTAT_THEME NO_COLOR

ESC=$'\e'
passes=0 fails=0
pass() { passes=$(( passes + 1 )); printf '  \033[32m✓\033[0m %s\n' "$1"; }
fail() { fails=$(( fails + 1 )); printf '  \033[31m✗\033[0m %s\n' "$1"; }
check() { local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }

has()      { grep -qF -- "$2" <<< "$1"; }
# (not iconv: the one in macOS 27 rejects valid text when a character crosses byte 1024)
utf8_ok()  { perl -MEncode -0777 -ne 'decode("UTF-8", $_, Encode::FB_CROAK)' <<< "$1" 2>/dev/null; }
no_color() { ! grep -q "$ESC" <<< "$1"; }

# Every line but the footer must be exactly 78 columns wide, colors aside.
widths_ok() {
  local plain bad=0 text
  # shellcheck disable=SC2001  # a ${1//pattern} is far too slow on these long lines in bash 3.2
  text=$(sed "s/${ESC}\[[0-9;]*m//g" <<< "$1")
  while IFS= read -r plain; do
    [[ $plain == "  macstat "* ]] && continue
    if (( ${#plain} != 78 )); then
      bad=1; printf '      %d columns: %s\n' "${#plain}" "$plain"
    fi
  done <<< "$text"
  return $bad
}

# No fixed palette colors: only the terminal's own (default, dim, basic colors).
terminal_colors_only() { ! grep -qE '[34]8;5;' <<< "$1"; }

# Every 256-color code is a shade of grey (232-255).
greys_only() { grep -oE '[34]8;5;[0-9]+' <<< "$1" | awk -F';' '$3 < 232 { bad = 1 } END { exit bad }'; }

# In the memory box, used + available + reserved come to the total (to rounding).
mem_adds_up() {
  awk '
    function b(v, u) { return v * (u == "TB" ? 2^40 : u == "GB" ? 2^30 : u == "MB" ? 2^20 : u == "KB" ? 2^10 : 1) }
    /^│ Used / { for (i = 1; i <= NF; i++) if ($i == "of") { used = b($(i-2), $(i-1)); total = b($(i+1), $(i+2)) } }
    /^│ Available / { avail = b($3, $4) }
    /^│ Reserved /  { res = b($3, $4) }
    END { d = used + avail + res - total; if (d < 0) d = -d
          if (total > 0 && avail > 0 && d < 0.2 * 2^30) exit 0
          printf "      used %.2f + available %.2f + reserved %.2f GiB, total %.2f GiB\n", used / 2^30, avail / 2^30, res / 2^30, total / 2^30
          exit 1 }' <<< "$1"
}

temp_dirs() { find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'macstat.*' 2>/dev/null | wc -l | tr -d ' '; }
before=$(temp_dirs)

echo "options"
version=$(./macstat --version)
check "--version prints a semantic version"  [ -n "$(grep -E '^macstat [0-9]+\.[0-9]+\.[0-9]+$' <<< "$version")" ]
check "--version matches VERSION in the script" grep -qx "VERSION=${version#macstat }" macstat
out=$(./macstat --help); status=$?
check "--help exits 0"                       [ "$status" -eq 0 ]
check "--help shows usage"                   has "$out" "Usage:"
out=$(./macstat --bogus 2>&1); status=$?
check "an unknown option exits 1"            [ "$status" -eq 1 ]
check "an unknown option is named"           has "$out" "unknown option '--bogus'"

echo "plain report"
out=$(./macstat); status=$?
check "exits 0"                              [ "$status" -eq 0 ]
for section in CPU Memory GPU Storage Network "Power & Thermal" "Top Processes" Health; do
  check "has the $section section"           has "$out" " $section "
done
check "has no color codes when piped"        no_color "$out"
check "every box line is 78 columns"         widths_ok "$out"

echo "memory breakdown"
for part in "Apps" "macOS (wired)" "Compressed" "Available" "Cached files" "Free" "Reserved" "Pressure" "Swap"; do
  check "lists $part"                        grep -qE "^│ (  . )?${part//[()]/.} " <<< "$out"
done
check "explains wired memory"                has "$out" "kernel, drivers and graphics"
check "used + available + reserved = total"  mem_adds_up "$out"
check "sums process memory by owner"         grep -qE '│   All [0-9]+ processes: .* yours · .* macOS' <<< "$out"

echo "color report"
out=$(./macstat --color); status=$?
check "exits 0"                              [ "$status" -eq 0 ]
check "has color codes"                      has "$out" "${ESC}["
check "is valid UTF-8"                       utf8_ok "$out"
check "every box line is 78 columns"         widths_ok "$out"
check "uses the terminal's colors by default" terminal_colors_only "$out"
check "dims the borders by default"          has "$out" "${ESC}[2m╭"

echo "themes"
for theme in calm vivid mono light; do
  out=$(./macstat --color --theme "$theme"); status=$?
  check "$theme: exits 0"                    [ "$status" -eq 0 ]
  check "$theme: every box line is 78 columns" widths_ok "$out"
  case $theme in
    calm)  check "calm: has the blue accent"  has "$out" "${ESC}[38;5;110m◆" ;;
    vivid) check "vivid: has the rainbow header" has "$out" "${ESC}[38;5;81m╭" ;;
    mono)  check "mono: uses only greys"     greys_only "$out" ;;
  esac
done
for flag in -c --colorful; do
  out=$(./macstat --color "$flag"); status=$?
  check "$flag gives the colorful look"      has "$out" "${ESC}[38;5;81m╭"
done
out=$(./macstat --color --theme terminal)
check "the terminal theme keeps to the terminal's colors" terminal_colors_only "$out"
out=$(MACSTAT_THEME=vivid ./macstat --color)
check "MACSTAT_THEME picks the theme"        has "$out" "${ESC}[38;5;81m╭"
out=$(MACSTAT_THEME=vivid ./macstat --color --theme=mono)
check "--theme wins over MACSTAT_THEME"      greys_only "$out"
out=$(./macstat --theme nope 2>&1); status=$?
check "an unknown theme exits 1"             [ "$status" -eq 1 ]
check "an unknown theme is named"            has "$out" "unknown theme 'nope'"
out=$(MACSTAT_THEME=nope ./macstat 2>&1); status=$?
check "a bad MACSTAT_THEME is reported"      has "$out" "unknown theme 'nope' in MACSTAT_THEME"
out=$(./macstat --theme 2>&1); status=$?
check "--theme without a name exits 1"       [ "$status" -eq 1 ]
out=$(./macstat --themes --color); status=$?
check "--themes exits 0"                     [ "$status" -eq 0 ]
for theme in terminal calm vivid mono light; do
  check "--themes shows $theme"              has "$out" " $theme "
done
check "--themes boxes are 78 columns"        widths_ok "$(grep '│' <<< "$out")"

echo "simulated laptop: low, worn battery and heat throttling"
out=$(PATH="$PWD/test/fixtures/laptop:$PATH" ./macstat --color); status=$?
check "exits 0"                              [ "$status" -eq 0 ]
check "shows the charge"                     has "$out" "discharging · 0:47 left"
check "shows battery health and cycles"      has "$out" "78% of design capacity · 1043 cycles · 31.8°C"
check "shows throttling"                     has "$out" "CPU limited to 80% by heat"
check "flags the low battery"                has "$out" "Battery is low (14%)"
check "flags the worn battery"               has "$out" "Battery is at 78% of its original capacity"
check "says it needs attention"              has "$out" "needs attention"
check "every box line is 78 columns"         widths_ok "$out"

echo "simulated Mac short on memory: compression, swap and elevated pressure"
out=$(PATH="$PWD/test/fixtures/busy:$PATH" ./macstat --color); status=$?
check "exits 0"                              [ "$status" -eq 0 ]
check "shows how much the compressor holds"  has "$out" "packs 32.0 GB of idle app memory"
check "shows the swap in use"                grep -qE 'Swap .* 1\.5 GB' <<< "$out"
check "shows the elevated pressure"          has "$out" "● Elevated"
check "flags the elevated pressure"          has "$out" "Memory pressure is elevated"
out=$(PATH="$PWD/test/fixtures/busy:$PATH" ./macstat)
check "used + available + reserved = total"  mem_adds_up "$out"
check "every box line is 78 columns"         widths_ok "$out"

echo "simulated Intel Mac with a very long name"
out=$(PATH="$PWD/test/fixtures/intel:$PATH" ./macstat --color); status=$?
check "exits 0"                              [ "$status" -eq 0 ]
check "tidies the Intel chip name"           has "$out" "Intel Core i9-9880H"
check "shows cores and threads"              has "$out" "8 cores · 16 threads"
check "trims the long name with …"           has "$out" "…"
check "every box line is 78 columns"         widths_ok "$out"

echo "cleanup"
check "leaves no temp folders behind"        [ "$(temp_dirs)" -eq "$before" ]

echo
if (( fails )); then printf '%d passed, \033[31m%d failed\033[0m\n' "$passes" "$fails"; exit 1; fi
printf '\033[32mall %d checks passed\033[0m\n' "$passes"
