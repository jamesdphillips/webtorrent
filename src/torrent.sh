. "$SRC_DIR/../lib/work.sh"
fail() { printf 'webtorrent: %s\n' "$*" >&2; exit 1; }
usage() { printf '%s\n' 'Usage: webtorrent info FILE.torrent' 'Torrent downloads are not implemented yet.'; }

torrent_info() {
    LC_ALL=C
    export LC_ALL
    work_open webtorrent-info
    od -An -v -tu1 "$source" > "$work/bytes" || fail 'cannot read torrent'
    awk -v info_file="$work/info" -f "$SRC_DIR/../lib/utf8.awk" \
        -f "$SRC_DIR/../lib/bencode.awk" -f "$SRC_DIR/../lib/bencode-json.awk" \
        -f "$SRC_DIR/torrent-info.awk" "$work/bytes" > "$work/json" || exit 1
    hash=$(openssl dgst -sha1 "$work/info") || fail 'cannot hash torrent info'
    hash=${hash##* }
    [ "${#hash}" -eq 40 ] || fail 'invalid SHA-1 result'
    case $hash in *[!0123456789abcdef]*) fail 'invalid SHA-1 result' ;; esac
    printf '{"InfoHash":"%s",' "$hash"
    cat "$work/json"
}
