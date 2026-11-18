seed_snapshot() {
    name=$(cat "$work/name")
    multi=$(cat "$work/multi")
    tab=$(printf '\t')
    : > "$work/payload"
    while IFS="$tab" read -r index size path suffix; do
        if [ "$multi" = yes ]; then relative=$name/$path; else relative=$name; fi
        check=$out; rest=$relative
        while :; do
            check=$check/${rest%%/*}
            [ ! -L "$check" ] || fail 'seed data must not use symbolic links'
            case $rest in */*) rest=${rest#*/} ;; *) break ;; esac
        done
        [ -f "$check" ] && [ "$(wc -c < "$check")" -eq "$size" ] || fail "missing or wrong-length seed file: $relative"
        cat "$check" >> "$work/payload" || exit 1
    done < "$work/files"
    verify_pieces || fail 'seed files failed torrent piece checks'
}
seed_close() {
    for child in "${read_child-}" "$net" "$ticker"; do
        [ -n "$child" ] || continue
        kill "$child" 2>/dev/null || :
        wait "$child" 2>/dev/null || :
    done
    seed_announce stopped 3 || :
    work_close
}
torrent_seed() {
    seed_snapshot
    . "$SRC_DIR/tracker.sh"
    . "$SRC_DIR/seed-tracker.sh"
    . "$SRC_DIR/seed-wire.sh"
    . "$SRC_DIR/../lib/peer-wire.sh"
    . "$SRC_DIR/../lib/peer-hello.sh"
    . "$SRC_DIR/../lib/metadata.sh"
    . "$SRC_DIR/seed-metadata.sh"
    openssl dgst -sha1 -binary "$work/info" > "$work/info-sha" || exit 1
    openssl rand 20 > "$work/peer-id" || exit 1
    info_query=$(percent_bytes "$work/info-sha")
    peer_query=$(percent_bytes "$work/peer-id")
    total=$(cat "$work/total")
    piece_length=$(cat "$work/piece-length")
    num_pieces=$(wc -l < "$work/hashes")
    [ "$piece_length" -le 4294967295 ] && [ "$num_pieces" -le 4294967295 ] || fail 'torrent exceeds peer wire limits'
    net= ticker= read_child=
    upload_total=0
    printf '0\n' > "$work/uploaded"
    trap seed_close 0
    trap '' PIPE
    (
        trap - 0
        sleeper=
        trap 'for child in "$sleeper" "${fetch_child-}" "${udp_request-}"; do
            [ -z "$child" ] || { kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; }
        done; exit' TERM INT HUP
        : > "$work/seed-ready"
        seed_announce started 30 || :
        while :; do
            sleep "$announce_delay" & sleeper=$!
            wait "$sleeper" || exit
            seed_announce '' 30 || :
        done
    ) & ticker=$!
    while [ ! -f "$work/seed-ready" ]; do
        kill -0 "$ticker" 2>/dev/null || fail 'seed tracker worker failed'
        sleep 1
    done
    printf 'webtorrent: verified %s; seeding TCP port %s (Ctrl-C to stop)\n' "$name" "$listen_port" >&2
    while :; do
        seed_connection || fail 'cannot listen on seed port'
    done
}
