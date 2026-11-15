. "$(dirname "$0")/common.sh"
REAL_TORRENT=${WEBTORRENT_ENGINE:-${XDG_CACHE_HOME:-$HOME/.cache}/webtorrent-cli/bin/torrent}
export REAL_TORRENT
announce=${WEBTORRENT_TRACKER:-wss://tracker.openwebtorrent.com}
mkdir "$work/seed"
printf 'WebTorrent-only test: %s\n' "${work##*/}" >"$work/seed/payload"
size=$(wc -c < "$work/seed/payload" | tr -d ' ')
{ printf 'd6:lengthi%se4:name7:payload12:piece lengthi65536e6:pieces20:' "$size"
  openssl dgst -sha1 -binary "$work/seed/payload"
  printf e
} >"$work/info"
torrent
# Force both peers to use WebRTC, with no ordinary torrent or webseed fallback.
cat >"$work/web-only" <<'SH'
#!/bin/sh
case $1 in
    download) shift
        exec "$REAL_TORRENT" download --no-tcp-peers --no-utp-peers \
            --no-dht --disable-webseeds --no-pex "$@" ;;
    *) exec "$REAL_TORRENT" "$@" ;;
esac
SH
chmod 755 "$work/web-only"
WEBTORRENT_ENGINE=$work/web-only
export WEBTORRENT_ENGINE
(cd "$work/seed" && exec "$WEBTORRENT_ENGINE" download --seed --no-progress \
    --no-port-forward --verify "$work/file.torrent") >"$work/seed.log" 2>&1 & seeder=$!
tries=0
until grep 'downloaded ALL' "$work/seed.log" >/dev/null; do
    tries=$((tries + 1))
    [ "$tries" -lt 15 ] && kill -0 "$seeder" 2>/dev/null || { cat "$work/seed.log" >&2; exit 1; }
    sleep 1
done
run 0 "$work/file.torrent" --stdout
cmp "$work/seed/payload" "$work/actual"
hash=$(openssl dgst -sha1 "$work/info" | sed 's/.*= //')
encoded=$(printf '%s' "$announce" | sed 's/%/%25/g; s/:/%3A/g; s|/|%2F|g; s/?/%3F/g; s/&/%26/g; s/=/%3D/g')
run 0 "magnet:?xt=urn:btih:$hash&tr=$encoded" --out "$work/out"
[ ! -s "$work/actual" ]
cmp "$work/seed/payload" "$work/out/payload"
printf 'PASS: WebRTC-only torrent/stdout and magnet/out through %s\n' "$announce"
