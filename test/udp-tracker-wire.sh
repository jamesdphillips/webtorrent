set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C
export LC_ALL
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-udp-wire.XXXXXXXX")
trap 'rm -rf "$work"' 0
run() {
    od -An -v -tu1 "$work/input" > "$work/bytes"
    awk -f lib/core/bytes.awk -f lib/tracker/udp.awk "$@" "$work/bytes" > "$work/out" 2> "$work/error"
}
printf '\001\002\003\004' > "$work/input"
run -v mode=connect
[ "$(od -An -v -tx1 "$work/out" | tr -d ' \n')" = 00000417271019800000000001020304 ]
printf '\000\000\000\000\001\002\003\004\001\002\003\004\200\377\000\011extra' > "$work/input"
run -v mode=response -v expected=0 -v transaction=16909060 -v cookie_file="$work/cookie"
printf '\001\002\003\004\200\377\000\011' > "$work/want"
cmp "$work/want" "$work/cookie"
status=0; run -v mode=response -v expected=0 -v transaction=99 || status=$?
[ "$status" -eq 2 ]
printf '\000\000\000\003\001\002\003\004error' > "$work/input"
status=0; run -v mode=response -v expected=0 -v transaction=16909060 || status=$?
[ "$status" -eq 1 ] && [ -s "$work/error" ]
{
    cat "$work/cookie"
    printf '\001\002\003\004'
    printf 'abcdefghijklmnopqrstABCDEFGHIJKLMNOPQRST'
    printf '\377\356\335\314'
} > "$work/input"
url=$(awk 'BEGIN{for(i=0;i<300;i++)printf "a"}')
run -v mode=announce -v event=2 -v downloaded=4 -v left=9007199254740991 -v uploaded=65536 -v port=6881 -v url="$url"
[ "$(wc -c < "$work/out")" -eq 402 ]
od -An -v -tu1 "$work/out" | awk '
{for(i=1;i<=NF;i++)b[++n]=$i}
END {
    hex="";for(i=57;i<=98;i++)hex=hex sprintf("%02x",b[i])
    if(hex!="0000000000000004001fffffffffffff00000000000100000000000200000000ffeeddcc000000c81ae1")exit 1
    if(b[99]!=2 || b[100]!=255 || b[356]!=2 || b[357]!=45)exit 1
    for(i=101;i<=355;i++)if(b[i]!=97)exit 1
    for(i=358;i<=402;i++)if(b[i]!=97)exit 1
}'
for family in 2 30; do
    {
        printf '\000\000\000\001\001\002\003\004\000\000\000\074\000\000\000\000\000\000\000\001'
        if [ "$family" -eq 2 ]; then printf '\177\000\000\001'
        else awk 'BEGIN{for(i=0;i<15;i++)printf "%c",0;printf "%c",1}'
        fi
        printf '\032\341'
    } > "$work/input"
    run -v mode=response -v expected=1 -v transaction=16909060 -v family="$family" -v interval_file="$work/interval"
    if [ "$family" -eq 2 ]; then [ "$(cat "$work/out")" = '127.0.0.1 6881 -' ]
    else [ "$(cat "$work/out")" = '0:0:0:0:0:0:0:1 6881 -' ]
    fi
    [ "$(cat "$work/interval")" -eq 60 ]
done
: > "$work/input"
: > "$work/delays"
for attempt in 0 1 2 3 4 5 6 7 8 9 10; do
    run -v mode=delay -v attempt="$attempt"
    cat "$work/out" >> "$work/delays"
done
printf '15000\n30000\n60000\n120000\n240000\n480000\n960000\n1920000\n3840000\n3840000\n3840000\n' > "$work/want"
cmp "$work/delays" "$work/want"
run -v mode=valid -v issued=100000 -v now=159999
if run -v mode=valid -v issued=100000 -v now=160000; then exit 1; fi
if run -v mode=valid -v issued=100000 -v now=99999; then exit 1; fi
mkdir "$work/url"
printf 'udp://[fe80::1%%25en0]:1337/path?auth=x\n' | awk -v directory="$work/url" -f lib/core/udp-url.awk
[ "$(cat "$work/url/host")" = fe80::1%en0 ]
[ "$(cat "$work/url/url-data")" = '/path?auth=x' ]
for url in 'udp://host:0/' 'udp://host:65536/' 'udp://-bad:80/' 'udp://user@host:80/' 'udp://::1:80/' 'udp://host:80/\bad'; do
    if printf '%s\n' "$url" | awk -v directory="$work/url" -f lib/core/udp-url.awk > "$work/out" 2> "$work/error"; then exit 1; fi
done
printf 'PASS: UDP tracker wire vectors, opaque cookies, 64-bit counts, IPv6, URL chunks, retry expiry\n'
