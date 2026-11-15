. "$SRC_DIR/../lib/work.sh"

fail() {
    printf 'webtorrent: %s\n' "$*" >&2
    exit 1
}

usage() {
    printf '%s\n' 'Usage: webtorrent [download] SOURCE [--out DIR | --stdout]' \
        '       webtorrent info FILE.torrent' \
        'SOURCE: torrent file, torrent URL, magnet URI, or info hash.'
}

engine() {
    mkdir -p "$1" || exit 1
    cd "$1" || exit 1
    exec "$engine" download --mmap --webtorrent --no-progress --no-port-forward --verify "$source"
}

# Keep bytes off stdout until the engine has checked the full download.
stdout_download() {
    work_open webtorrent
    mkdir "$work/data" || exit 1
    engine "$work/data" >&2 &
    child=$!
    wait "$child"
    result=$?
    child=
    [ "$result" -eq 0 ] || exit "$result"
    link_largest "$work/data" "$work/payload" || exit 1
    [ -f "$work/payload" ] || fail 'no file downloaded'
    cat "$work/payload"
}
