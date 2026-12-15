#!/bin/bash
#
# Tests for macstat. Run from anywhere:  test/run.sh
#
# Each scenario runs the real script; the fixtures directories put fake
# versions of a few system commands first on PATH to simulate other Macs.

cd "$(dirname "$0")/.." || exit 1
export LC_ALL=en_US.UTF-8

ESC=$'\e'
passes=0 fails=0
pass() { passes=$(( passes + 1 )); printf '  \033[32m✓\033[0m %s\n' "$1"; }
fail() { fails=$(( fails + 1 )); printf '  \033[31m✗\033[0m %s\n' "$1"; }
check() { local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }

has()      { grep -qF -- "$2" <<< "$1"; }
utf8_ok()  { iconv -f UTF-8 -t UTF-8 <<< "$1" >/dev/null 2>&1; }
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

echo "color report"
out=$(./macstat --color); status=$?
check "exits 0"                              [ "$status" -eq 0 ]
check "has color codes"                      has "$out" "${ESC}["
check "is valid UTF-8"                       utf8_ok "$out"
check "every box line is 78 columns"         widths_ok "$out"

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
