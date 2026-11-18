metadata_peer() (
    net= read_child=
    trap 'for child in "$read_child" "$net"; do
        [ -z "$child" ] || { kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; }
    done' 0
    trap 'exit 1' INT HUP TERM
    peer_open && peer_hello extended || exit 1
    flag=$(od -An -j25 -N1 -tu1 "$work/handshake")
    [ "$((flag/16%2))" -eq 1 ] || exit 1
    printf 'd1:md11:ut_metadatai1eee' > "$work/extension"
    peer_extended 0 "$work/extension" || exit 1
    remote_id=0; metadata_size=0; part=0; messages=0
    : > "$work/metadata"
    while :; do
        if [ "$remote_id" -eq 0 ]; then
            messages=$((messages+1)); [ "$messages" -le 128 ] || exit 1
            peer_frame || exit 1
            [ "$type" -eq 20 ] || continue
            event=$(metadata_event) || exit 1
            set -- $event
            [ "$1" = hello ] || continue
            remote_id=$2; metadata_size=$3
            continue
        fi
        printf 'd8:msg_typei0e5:piecei%see' "$part" > "$work/extension"
        peer_extended "$remote_id" "$work/extension" || exit 1
        messages=0
        while :; do
            messages=$((messages+1)); [ "$messages" -le 128 ] || exit 1
            peer_frame || exit 1
            [ "$type" -eq 20 ] || continue
            event=$(metadata_event) || exit 1
            set -- $event
            case $1 in
                hello) remote_id=$2; metadata_size=$3; [ "$remote_id" -ne 0 ] || exit 1 ;;
                reject) exit 1 ;;
                request)
                    printf 'd8:msg_typei2e5:piecei%see' "$2" > "$work/extension"
                    peer_extended "$remote_id" "$work/extension" || exit 1 ;;
                data)
                    metadata_size=$2
                    cat "$work/metadata-block" >> "$work/metadata" || exit 1
                    part=$((part+1))
                    break ;;
            esac
        done
        [ "$((part*16384))" -lt "$metadata_size" ] || break
    done
    openssl dgst -sha1 -binary "$work/metadata" > "$work/metadata-sha" || exit 1
    cmp -s "$work/metadata-sha" "$work/info-sha"
)
magnet_resolve() {
    printf '%s\n' "$source" | awk -v directory="$work" -f "$SRC_DIR/magnet.awk" || exit 1
    . "$SRC_DIR/tracker.sh"
    . "$SRC_DIR/../lib/peer-wire.sh"
    . "$SRC_DIR/../lib/peer-hello.sh"
    . "$SRC_DIR/../lib/metadata.sh"
    tracker_peers || fail 'no peers found for magnet metadata'
    acquired=no
    while read -r host port expected_id; do
        if metadata_peer; then acquired=yes; break; fi
    done < "$work/peers"
    [ "$acquired" = yes ] || fail 'no peer supplied hash-verified magnet metadata'
    { cat "$work/magnet-prefix" "$work/metadata"; printf e; } > "$work/source.torrent"
    source=$work/source.torrent
}
