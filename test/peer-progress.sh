set -eu
cd "$(dirname "$0")/.."
. ./lib/core/children.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-peer-progress.XXXXXXXX")
reader=
trap 'stop_children "$reader";exec 9>&-;rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
mkfifo "$work/input"
exec 9<>"$work/input"
printf '1000\n' > "$work/clock"
dash test/peer-progress-reader.sh "$work" 9>&- & reader=$!
tries=0
until [ -f "$work/ready" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01;done
printf A >&9
tries=0
until [ -f "$work/bytes" ] && [ "$(wc -c < "$work/bytes")" -eq 1 ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01;done
for clock in 2000 3000;do
    printf '%s\n' "$clock" > "$work/clock"
    kill -USR1 "$reader"
    tries=0
    until [ -f "$work/polled" ] && [ "$(cat "$work/polled")" = "$clock" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01;done
    [ "$(cat "$work/activity")" = 2000 ]
done
printf BCD >&9
wait "$reader";reader=
[ "$(cat "$work/bytes")" = ABCD ]
printf 'PASS: partial peer reads refresh activity for received bytes, while stalled reads keep their deadline\n'
