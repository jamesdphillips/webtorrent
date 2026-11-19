set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-pex-update.XXXXXXXX")
trap 'rm -rf "$work"' 0
: > "$work/sent"
: > "$work/received"
update() {
    awk -v owner=A -v state="$work/sent" -v next_state="$work/next" \
        -f lib/pex/update.awk "$work/live" > "$work/update"
    [ ! -s "$work/update" ] || {
        { printf '\024\002';cat "$work/update"; } | od -An -v -tu1 > "$work/bytes"
        awk -v old_id=17 -v initial=0 -v source=S -v state="$work/received" \
            -v next_state="$work/decoded" -f lib/core/bencode.awk -f lib/pex/wire.awk \
            "$work/bytes" > "$work/id"
        [ "$(cat "$work/id")" -eq 17 ]
        mv "$work/decoded" "$work/received"
    }
    mv "$work/next" "$work/sent"
}
printf 'A 7f0000011ae1\nB 7f0000021ae2\nC 000000000000000000000000000000011ae3\nD 7f0000021ae2\n' > "$work/live"
update
[ "$(wc -l < "$work/sent")" -eq 2 ]
grep '^S 127.0.0.2 6882 0$' "$work/received" >/dev/null
grep '^S 0:0:0:0:0:0:0:1 6883 0$' "$work/received" >/dev/null
update;[ ! -s "$work/update" ]
# A duplicate connection closing does not withdraw the still-connected contact.
sed '/^D /d' "$work/live" > "$work/live-next";mv "$work/live-next" "$work/live"
update;[ ! -s "$work/update" ]
printf 'A 7f0000011ae1\n' > "$work/live"
update;[ ! -s "$work/received" ] && [ ! -s "$work/sent" ]
# Each update obeys the combined IPv4/IPv6 50-contact bound.
awk 'BEGIN{for(i=1;i<=113;i++)printf "B 0a0000%02x1ae1\n",i}' > "$work/live"
update;[ "$(wc -l < "$work/sent")" -eq 50 ]
update;[ "$(wc -l < "$work/sent")" -eq 100 ]
update;[ "$(wc -l < "$work/sent")" -eq 113 ]
: > "$work/live"
update;[ "$(wc -l < "$work/sent")" -eq 63 ]
update;[ "$(wc -l < "$work/sent")" -eq 13 ]
update;[ ! -s "$work/sent" ] && [ ! -s "$work/received" ]
printf 'PASS: PEX update proof, live IPv4/IPv6, self/duplicate exclusion, withdrawals, bounded batches\n'
