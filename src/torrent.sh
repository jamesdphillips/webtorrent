. "$SRC_DIR/../lib/work.sh"
. "$SRC_DIR/../lib/http.sh"
fail() { printf 'webtorrent: %s\n' "$*" >&2; exit 1; }
usage() { printf '%s\n' 'Usage: webtorrent [download] SOURCE [--out DIR | --stdout]' '       webtorrent info SOURCE' '       webtorrent seed SOURCE [--out DIR] [--port NUMBER]' 'SOURCE: torrent file, HTTP/HTTPS URL, or v1 magnet URI.'; }

torrent_run() {
    LC_ALL=C
    export LC_ALL
    work_open webtorrent-info
    case $source in
        magnet:\?*) . "$SRC_DIR/magnet.sh"; magnet_resolve ;;
        http://*|https://*)
            fetch_file "$source" 16777216 "$work/source.torrent" 60 || fail 'cannot fetch torrent metadata'
            source=$work/source.torrent ;;
    esac
    od -An -v -tu1 "$source" > "$work/bytes" || fail 'cannot read torrent'
    awk -v info_file="$work/info" -f "$SRC_DIR/../lib/utf8.awk" \
        -f "$SRC_DIR/../lib/bencode.awk" -f "$SRC_DIR/../lib/bencode-json.awk" \
        -f "$SRC_DIR/tracker-plan.awk" -f "$SRC_DIR/torrent-plan.awk" -f "$SRC_DIR/torrent-info.awk" \
        -v plan_dir="$work" -v download="$([ "$mode" != info ] && printf yes)" \
        "$work/bytes" > "$work/json" || exit 1
    if [ "$mode" != info ]; then
        . "$SRC_DIR/download.sh"
        if [ "$mode" = seed ]; then
            . "$SRC_DIR/seed.sh"
            torrent_seed
            return
        fi
        torrent_download
        return
    fi
    hash=$(openssl dgst -sha1 "$work/info") || fail 'cannot hash torrent info'
    hash=${hash##* }
    [ "${#hash}" -eq 40 ] || fail 'invalid SHA-1 result'
    case $hash in *[!0123456789abcdef]*) fail 'invalid SHA-1 result' ;; esac
    printf '{"InfoHash":"%s",' "$hash"
    cat "$work/json"
}
