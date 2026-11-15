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

clean() {
    if [ -n "$child" ]; then
        kill "$child" 2>/dev/null || :
        wait "$child" 2>/dev/null || :
    fi
    rm -rf "$work"
}

# Keep bytes off stdout until the engine has checked the full download.
stdout_download() {
    work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent.XXXXXXXX") || exit 1
    child=
    trap 'clean' 0
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
    mkdir "$work/data" || exit 1
    engine --dir="$work/data" -- "$source" >&2 &
    child=$!
    wait "$child"
    result=$?
    child=
    [ "$result" -eq 0 ] || exit "$result"
    # Link the largest file; no path text is parsed or split.
    find "$work/data" -type f -exec sh -c '
        target=$1
        shift
        for file do
            size=$(wc -c < "$file") || exit 1
            old=-1
            if [ -f "$target" ]; then old=$(wc -c < "$target"); fi
            if [ "$size" -gt "$old" ]; then
                ln -f "$file" "$target" || exit 1
            fi
        done
    ' sh "$work/payload" {} + || exit 1
    [ -f "$work/payload" ] || fail 'no file downloaded'
    cat "$work/payload"
}
