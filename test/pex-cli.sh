set -eu
export WEBTORRENT_DHT=no
pex_shell=${PEX_SHELL-dash}
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-pex-cli.XXXXXXXX")
bootstrap= payload= tracker=
cleanup() {
    for pid in "$bootstrap" "$payload" "$tracker"; do [ -z "$pid" ] || { kill "$pid" 2>/dev/null || :;wait "$pid" 2>/dev/null || :; };done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT TERM HUP
base=$((42000+$$%10000)); boot=$((base+1)); target=$((base+2))
mkdir "$work/seed"
awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' > "$work/seed/tiny"
{
    printf 'd6:lengthi40000e4:name4:tiny12:piece lengthi20000e6:pieces40:'
    dd if="$work/seed/tiny" bs=20000 count=1 2>/dev/null | openssl dgst -sha1 -binary
    dd if="$work/seed/tiny" bs=20000 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
    printf e
} > "$work/info"
hash=$(openssl dgst -sha1 "$work/info");hash=${hash##* }
url=http://127.0.0.1:$base/announce
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url";cat "$work/info";printf e; } > "$work/file.torrent"
{
    printf 'd8:intervali60e5:peers6:'
    awk -v p="$boot" 'BEGIN{printf "%c%c%c%c%c%c",127,0,0,1,int(p/256),p%256}'
    printf e
} > "$work/tracker"
dash test/webseed-server.sh "$base" "$work/tracker" & tracker=$!
"$pex_shell" bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$target" > "$work/seed.out" 2> "$work/seed.error" & payload=$!
sleep 1
for mode in good ipv6 dropped disabled wrong-id; do
    dash test/pex-server.sh "$boot" "$target" "$mode" "$work/checked" > "$work/bootstrap.log" 2>&1 & bootstrap=$!
    sleep 1
    status=0
    "$pex_shell" bin/webtorrent "$work/file.torrent" --out "$work/out" > "$work/stdout" 2> "$work/error" || status=$?
    [ -s "$work/checked" ] || { cat "$work/bootstrap.log";exit 1; }
    if [ "$mode" = good ] || [ "$mode" = ipv6 ]; then
        [ "$status" -eq 0 ] || { cat "$work/error" "$work/bootstrap.log";exit 1; }
        cmp "$work/seed/tiny" "$work/out/tiny"
    else
        [ "$status" -ne 0 ] && [ ! -e "$work/out/tiny" ]
        if grep "contacting peer .*:$target" "$work/error" >/dev/null; then exit 1; fi
    fi
    kill "$bootstrap" 2>/dev/null || :;wait "$bootstrap" 2>/dev/null || :;bootstrap=
    rm -rf "$work/out";rm "$work/checked"
done
dd if="$work/info" bs=1 count="$(($(wc -c < "$work/info")-1))" 2>/dev/null > "$work/private-info"
printf '7:privatei1ee' >> "$work/private-info"
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url";cat "$work/private-info";printf e; } > "$work/private.torrent"
dash test/pex-server.sh "$boot" "$target" private "$work/checked" > "$work/bootstrap.log" 2>&1 & bootstrap=$!
sleep 1
if "$pex_shell" bin/webtorrent "$work/private.torrent" --out "$work/out" > "$work/stdout" 2> "$work/error"; then exit 1; fi
[ -s "$work/checked" ]
if grep "contacting peer .*:$target" "$work/error" >/dev/null; then exit 1; fi
kill "$bootstrap" 2>/dev/null || :;wait "$bootstrap" 2>/dev/null || :;bootstrap=
rm "$work/checked"
dash test/pex-server.sh "$boot" "$target" good "$work/checked" > "$work/bootstrap.log" 2>&1 & bootstrap=$!
sleep 1
"$pex_shell" bin/webtorrent "magnet:?xt=urn:btih:$hash&x.pe=127.0.0.1:$boot" --out "$work/out" > "$work/stdout" 2> "$work/error" || { cat "$work/error";exit 1; }
cmp "$work/seed/tiny" "$work/out/tiny"
wait "$bootstrap" 2>/dev/null || :;bootstrap=
printf 'PASS: CLI PEX discovery, per-peer IDs, disabled/unknown IDs, metadata and payload\n'
