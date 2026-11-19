set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
. ./lib/core/children.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-seed-tiny.XXXXXXXX")
seeder=
cleanup() {
    result=$?
    stop_children "$seeder"
    if [ "$result" -eq 0 ];then rm -rf "$work";else printf 'Kept %s\n' "$work" >&2;fi
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
mkdir "$work/seed" "$work/temp"
TMPDIR=$work/temp;export TMPDIR
printf hi > "$work/seed/tiny"
{
    printf 'd6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$work/seed/tiny"
    printf e
} > "$work/info"
hash=$(openssl dgst -sha1 "$work/info");hash=${hash##* }
{ printf d4:info;cat "$work/info";printf e; } > "$work/file.torrent"
port=$((62000+$$%2000))
dash bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/out" 2> "$work/seed.error" & seeder=$!
tries=0
until grep 'seeding TCP' "$work/seed.error" >/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
for round in 1 2 3;do
    dash bin/webtorrent "magnet:?xt=urn:btih:$hash&x.pe=127.0.0.1:$port" --transport utp --stdout \
        > "$work/result" 2> "$work/error" || { cat "$work/error" "$work/seed.error";exit 1; }
    cmp "$work/seed/tiny" "$work/result"
done
printf 'PASS: repeated tiny CLI uTP magnet downloads and stdout output\n'
