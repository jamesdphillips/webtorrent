fetch_file() {
    curl --disable --fail --location --silent --show-error --globoff \
        --proto '=http,https' --proto-redir '=http,https' --max-redirs 5 \
        --connect-timeout 15 --speed-time 30 --speed-limit 1 \
        --max-filesize "$2" --output "$3" -- "$1"
}
verify_pieces() {
    piece=0
    piece_length=$(cat "$work/piece-length")
    while IFS= read -r expected; do
        actual=$(dd if="$work/payload" bs="$piece_length" skip="$piece" count=1 2>/dev/null | openssl dgst -sha1) || return 1
        [ "${actual##* }" = "$expected" ] || return 1
        piece=$((piece + 1))
    done < "$work/hashes"
}
seed_download() {
    : > "$work/payload"
    while IFS="$tab" read -r index size path suffix; do
        case $seed in
            */) url=$seed$suffix ;;
            *) if [ "$multi" = yes ]; then url=$seed/$suffix; else url=$seed; fi ;;
        esac
        printf 'webtorrent: fetching %s\n' "$path" >&2
        if [ "$size" -eq 0 ]; then : > "$work/data/$index"
        else fetch_file "$url" "$size" "$work/data/$index" || return 1
        fi
        [ "$(wc -c < "$work/data/$index")" -eq "$size" ] || return 1
        cat "$work/data/$index" >> "$work/payload" || return 1
    done < "$work/files"
    verify_pieces
}
torrent_download() {
    [ -s "$work/seeds" ] || fail 'no HTTP seeds; peer downloads are not implemented yet'
    mkdir "$work/data" || exit 1
    name=$(cat "$work/name")
    if [ "$stream" = no ]; then
        [ ! -e "$out/$name" ] && [ ! -L "$out/$name" ] || fail 'output already exists'
    fi
    multi=$(cat "$work/multi")
    tab=$(printf '\t')
    downloaded=no
    while IFS= read -r seed; do
        if seed_download; then downloaded=yes; break; fi
        printf 'webtorrent: seed failed length or piece checks; trying next\n' >&2
    done < "$work/seeds"
    [ "$downloaded" = yes ] || fail 'no seed supplied verified torrent data'
    if [ "$stream" = yes ]; then
        largest=0; selected=1
        while IFS="$tab" read -r index size path suffix; do
            if [ "$size" -gt "$largest" ]; then largest=$size; selected=$index; fi
        done < "$work/files"
        cat "$work/data/$selected"
        return
    fi
    mkdir -p "$out" || exit 1
    [ ! -e "$out/$name" ] && [ ! -L "$out/$name" ] || fail 'output already exists'
    stage=$(mktemp -d "$out/.webtorrent.XXXXXXXX") || exit 1
    if [ "$multi" = yes ]; then
        mkdir "$stage/$name" || exit 1
        while IFS="$tab" read -r index size path suffix; do
            mkdir -p "$(dirname "$stage/$name/$path")" || exit 1
            [ ! -e "$stage/$name/$path" ] || fail 'colliding output paths'
            mv "$work/data/$index" "$stage/$name/$path" || exit 1
        done < "$work/files"
    else mv "$work/data/1" "$stage/$name" || exit 1
    fi
    [ ! -e "$out/$name" ] && [ ! -L "$out/$name" ] || fail 'output already exists'
    mv "$stage/$name" "$out/$name" || exit 1
    printf 'webtorrent: downloaded and verified %s\n' "$out/$name" >&2
}
