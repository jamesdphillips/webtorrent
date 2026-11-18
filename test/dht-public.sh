set -eu
export WEBTORRENT_DHT=yes
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LIB_DIR=$PWD/lib
. ./lib/core/children.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-dht-public.XXXXXXXX")
client=
trap 'stop_children "$client"; rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/temp"
uri="magnet:?xt=urn:btih:$(openssl rand -hex 20)"
TMPDIR=$work/temp bin/webtorrent info "$uri" --state "$work/state" > "$work/out" 2> "$work/error" & client=$!
tries=0;verified=no
while kill -0 "$client" 2>/dev/null && [ "$tries" -lt 30 ]; do
    for routes in "$work/temp"/*/dht/routes; do
        if [ -s "$routes" ]; then verified=yes;break;fi
    done
    [ "$verified" = no ] || break
    tries=$((tries+1));sleep 1
done
stop_children "$client";client=
[ "$verified" = yes ] || { cat "$work/error";exit 1; }
[ -s "$work/state/dht-routes" ]
[ ! -s "$work/out" ]
[ "$(find "$work/temp" -type d | wc -l)" -eq 1 ]
printf 'PASS: CLI default public bootstrap, verified route cache, cancellation; no torrent announced\n'
