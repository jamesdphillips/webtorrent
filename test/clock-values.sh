set -eu
cd "$(dirname "$0")/.."
. "${CLOCK_RUNTIME-lib/core/clock.sh}"
work=$(mktemp -d /private/tmp/webtorrent-clock-values.XXXXXXXX)
trap 'rm -rf "$work"' 0
CLOCK_INPUT=$work/input;export CLOCK_INPUT
printf '#!/bin/sh\ncat "$CLOCK_INPUT"\n' >"$work/clock"
chmod 700 "$work/clock"
checks=0
clock_case(){
 printf '%b' "$2" >"$work/input"
 result=0;actual=$(transport_now "$work/clock" 2>"$work/error")||result=$?
 if [ "$1" = reject ];then
  [ "$result" -ne 0 ]&&[ -z "$actual" ]||{ printf 'FAIL: clock accepted malformed input (%s bytes)\n' "$(wc -c <"$work/input")" >&2;exit 1; }
 else
  [ "$result" = 0 ]&&[ "$actual" = "$1" ]||{ printf 'FAIL: clock %s != %s (status %s)\n' "$actual" "$1" "$result" >&2;exit 1; }
 fi
 checks=$((checks+1))
}
clock_case 0 '\0001\0000\0000\0000\0000\0000\0000\0000'
clock_case 0 '\0077\0102\0017\0000\0000\0000\0000\0000'
clock_case 1 '\0100\0102\0017\0000\0000\0000\0000\0000'
clock_case 1234567890 '\0300\0272\0212\0074\0325\0142\0004\0000'
clock_case 9007199999 '\0377\0277\0153\0054\0000\0000\0040\0000'
clock_case 9223372036854 '\0377\0377\0377\0377\0377\0377\0377\0177'
clock_case reject ''
clock_case reject '\0001'
clock_case reject '\0001\0000\0000\0000\0000\0000\0000'
clock_case reject '\0001\0000\0000\0000\0000\0000\0000\0000\0000'
clock_case reject '\0001\0000\0000\0000\0000\0000\0000\0000\0000\0000\0000\0000\0000\0000\0000\0000'
clock_case reject '\0000\0000\0000\0000\0000\0000\0000\0000'
clock_case reject '\0000\0000\0000\0000\0000\0000\0000\0200'
clock_case reject '\0377\0377\0377\0377\0377\0377\0377\0377'
printf 'PASS: exact native clock milliseconds, positive range and strict eight-byte input (%s checks)\n' "$checks"
