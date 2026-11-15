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
    exec aria2c --no-conf --console-log-level=warn --summary-interval=0 \
        --download-result=hide --seed-time=0 --check-integrity=true \
        --follow-torrent=mem --file-allocation=none --auto-file-renaming=false \
        --enable-dht=true --enable-dht6=false \
        --dht-file-path=/dev/null --dht-file-path6=/dev/null "$@"
}

# Keep bytes off stdout until the engine has checked the full download.
stdout_download() {
    work_open webtorrent
    mkdir "$work/data" || exit 1
    engine --dir="$work/data" -- "$source" >&2 &
    child=$!
    wait "$child"
    result=$?
    child=
    [ "$result" -eq 0 ] || exit "$result"
    link_largest "$work/data" "$work/payload" || exit 1
    [ -f "$work/payload" ] || fail 'no file downloaded'
    cat "$work/payload"
}
