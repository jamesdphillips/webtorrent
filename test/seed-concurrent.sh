set -eu
export WEBTORRENT_DHT=${SEED_TEST_DHT-no}
seed_shell=${SEED_POOL_SHELL-dash}
cd "$(dirname "$0")/.."
if [ -r lib/rtc/seed-sessions.sh ];then
 dash test/rtc-seed-data.sh
 /bin/sh test/rtc-seed-data.sh
fi
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-seed-pool.XXXXXXXX")
seeder= held= first= second= tracker=
cleanup() {
    for pid in "$seeder" "$held" "$first" "$second" "$tracker"; do
        [ -z "$pid" ] || { kill "$pid" 2>/dev/null || :;wait "$pid" 2>/dev/null || :; }
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT TERM HUP
port=$((42000+$$%10000)); announce=$((port+1))
mkdir "$work/seed" "$work/temp"
TMPDIR=$work/temp;export TMPDIR
awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' > "$work/payload"
cp "$work/payload" "$work/seed/tiny"
{
    printf 'd6:lengthi40000e4:name4:tiny12:piece lengthi20000e6:pieces40:'
    dd if="$work/payload" bs=20000 count=1 2>/dev/null | openssl dgst -sha1 -binary
    dd if="$work/payload" bs=20000 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
    printf e
} > "$work/info"
hash=$(openssl dgst -sha1 "$work/info");hash=${hash##* }
magnet="magnet:?xt=urn:btih:$hash&x.pe=127.0.0.1:$port"
url=http://127.0.0.1:$announce/announce
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url";cat "$work/info";printf e; } > "$work/file.torrent"
{
    printf 'd8:intervali60e5:peers6:'
    awk -v p="$port" 'BEGIN{printf "%c%c%c%c%c%c",127,0,0,1,int(p/256),p%256}'
    printf e
} > "$work/tracker"
dash test/webseed-server.sh "$announce" "$work/tracker" & tracker=$!
"$seed_shell" bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
tries=0
until grep 'seeding TCP' "$work/seed.error" >/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ] || { cat "$work/seed.error";exit 1; };sleep .1;done
root=$(dirname "$(find "$work/temp" -name tcp-ready)")
controller=$(cat "$root/tcp-ready")
. ./test/seed-profile.sh
[ "$(wc -w < "$root/workers")" -eq 16 ]
dash test/seed-hold-client.sh "$port" "$work/info" "$work/held.ready" "$work/hello" "${SEED_SECOND_TRANSPORT-auto}" > "$work/held.log" 2>&1 & held=$!
tries=0
until [ -f "$work/held.ready" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
for peer_dir in "$root"/peers/*;do [ ! -f "$peer_dir/activity" ] || held_dir=$peer_dir;done
dd if="$work/hello" bs=1 skip=48 count=20 2>/dev/null > "$work/peer-id"
cmp "$root/peer-id" "$work/peer-id"
[ "$(ls -i "$root/payload" | awk '{print $1}')" = "$(ls -i "$held_dir/payload" | awk '{print $1}')" ]
# Editing the original cannot alter the verified shared snapshot.
printf X | dd of="$work/seed/tiny" bs=1 seek=123 conv=notrunc 2>/dev/null
"$seed_shell" bin/webtorrent "$magnet" --out "$work/a" > "$work/a.out" 2> "$work/a.error" & first=$!
"$seed_shell" bin/webtorrent "$magnet" "--transport=${SEED_SECOND_TRANSPORT-auto}" --out "$work/b" > "$work/b.out" 2> "$work/b.error" & second=$!
wait "$first" || { cat "$work/a.error" "$work/seed.error";exit 1; };first=
wait "$second" || { cat "$work/b.error" "$work/seed.error";exit 1; };second=
cmp "$work/payload" "$work/a/tiny";cmp "$work/payload" "$work/b/tiny"
kill -0 "$held"
tries=0
until [ "$(cat "$root/uploaded")" -eq 80000 ];do tries=$((tries+1));[ "$tries" -lt 50 ];sleep .1;done
# The mixed transfer may outlast the idle limit; that peer sends keepalives.
if [ "${SEED_SECOND_TRANSPORT-auto}" = utp ];then
    kill "$held";wait "$held" || :;held=
else
# Expire the real blocked read without waiting two minutes.
printf '1\n' > "$held_dir/activity-next";mv "$held_dir/activity-next" "$held_dir/activity"
tries=0
while kill -0 "$held" 2>/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
wait "$held" || :;held=
fi
kill "$seeder";wait "$seeder" || :;seeder=
if kill -0 "$controller" 2>/dev/null;then exit 1;fi
grep event=stopped "$work/tracker.log" | grep uploaded=80000 >/dev/null
[ ! -s "$work/seed.out" ]
[ "$(find "$work/temp" -type d | wc -l)" -eq 1 ]
. ./test/seed-supervision.sh
printf 'PASS: concurrent seed peers, shared snapshot/identity, summed uploads and supervision\n'
