set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-pex-live.XXXXXXXX")
seed= v4= v6= recipient=
cleanup() {
    for pid in "$recipient" "$v4" "$v6" "$seed";do
        [ -z "$pid" ] || { kill "$pid" 2>/dev/null || :;wait "$pid" 2>/dev/null || :; }
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
port=$((42000+$$%10000))
mkdir "$work/seed" "$work/temp"
TMPDIR=$work/temp;export TMPDIR
printf hi > "$work/seed/tiny"
{ printf 'd6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
  openssl dgst -sha1 -binary "$work/seed/tiny";printf e;
} > "$work/info"
{ printf d4:info;cat "$work/info";printf e; } > "$work/file.torrent"
bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/out" 2> "$work/error" & seed=$!
tries=0
until grep 'seeding TCP' "$work/error" >/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ] || { cat "$work/error";exit 1; };sleep .1;done
root=$(dirname "$(find "$work/temp" -name tcp-ready)")
dash test/pex-live-client.sh "$port" "$work/info" "$work/v4" 127.0.0.1 6881 0 > "$work/v4.log" 2>&1 & v4=$!
dash test/pex-live-client.sh "$port" "$work/info" "$work/v6" ::1 6882 0 > "$work/v6.log" 2>&1 & v6=$!
tries=0
until [ "$(wc -l < "$root/pex-live")" -eq 2 ];do tries=$((tries+1));[ "$tries" -lt 100 ] || { cat "$work/error" "$work/v4.log" "$work/v6.log";exit 1; };sleep .1;done
dash test/pex-live-client.sh "$port" "$work/info" "$work/receiver" 127.0.0.1 6883 17 > "$work/receiver.log" 2>&1 & recipient=$!
tries=0
until [ -s "$work/receiver/updates" ];do tries=$((tries+1));[ "$tries" -lt 100 ] || { cat "$work/error" "$work/receiver.log";exit 1; };sleep .1;done
[ "$(cat "$work/receiver/updates")" -eq 1 ]
[ "$(wc -l < "$work/receiver/state")" -eq 2 ]
grep '^S 127.0.0.1 6881 0$' "$work/receiver/state" >/dev/null
grep '^S 0:0:0:0:0:0:0:1 6882 0$' "$work/receiver/state" >/dev/null
# Change the recipient's ID without resetting its rate limit or sent roster.
printf 'd1:md6:ut_pexi23eee' > "$work/map"
{ awk -v n="$(($(wc -c < "$work/map")+2))" 'BEGIN{printf "%c%c%c%c",0,0,0,n}'
  printf '\024\000';cat "$work/map";
} > "$work/receiver/in"
kill "$v4" "$v6";wait "$v4" || :;wait "$v6" || :;v4=;v6=
sleep 3
[ "$(cat "$work/receiver/updates")" -eq 1 ]
tries=0
until [ "$(cat "$work/receiver/updates")" -eq 2 ];do tries=$((tries+1));[ "$tries" -lt 70 ] || { cat "$work/error" "$work/receiver.log";exit 1; };sleep 1;done
[ ! -s "$work/receiver/state" ]
[ "$(od -An -j1 -N1 -tu1 "$work/receiver/update.2")" -eq 23 ]
[ "$(($(cat "$work/receiver/time.2")-$(cat "$work/receiver/time.1")))" -ge 59 ]
. ./test/pex-live-private.sh
printf 'PASS: live PEX socket IPv4/IPv6, idle withdrawals, minute batching, changed ID, self exclusion\n'
