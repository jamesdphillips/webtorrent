peer_transfer() (
    net=
    trap '[ -z "$net" ] || { kill "$net" 2>/dev/null || :; wait "$net" 2>/dev/null || :; }' 0
    trap 'exit 1' INT HUP TERM
    rm -f "$work/peer.in" "$work/peer.out"
    mkfifo "$work/peer.in" "$work/peer.out" || exit 1
    exec 3<>"$work/peer.in"
    nc -w 30 "$host" "$port" < "$work/peer.in" > "$work/peer.out" 3>&- & net=$!
    exec 4<"$work/peer.out"
    { printf '\023BitTorrent protocol\000\000\000\000\000\000\000\000'
      cat "$work/info-sha" "$work/peer-id"
    } >&3
    peer_read 68 "$work/handshake" || exit 1
    dd if="$work/handshake" bs=1 count=20 2>/dev/null > "$work/protocol"
    printf '\023BitTorrent protocol' > "$work/expected-protocol"
    cmp -s "$work/protocol" "$work/expected-protocol" || exit 1
    dd if="$work/handshake" bs=1 skip=28 count=20 2>/dev/null > "$work/remote-sha"
    cmp -s "$work/remote-sha" "$work/info-sha" || exit 1
    if [ "$expected_id" != - ]; then
        received_id=$(dd if="$work/handshake" bs=1 skip=48 count=20 2>/dev/null | od -An -v -tx1 | tr -d ' \n')
        [ "$received_id" = "$expected_id" ] || exit 1
    fi
    peer_send 2 || exit 1
    choked=yes; known=no
    : > "$work/available"
    messages=0
    while [ "$choked" = yes ]; do
        messages=$((messages+1)); [ "$messages" -le 256 ] || exit 1
        peer_message || exit 1
    done
    index=0
    while IFS= read -r expected; do
        if [ -f "$work/pieces/$index" ]; then index=$((index+1)); continue; fi
        if [ "$known" = yes ] && ! grep -Fx "$index" "$work/available" >/dev/null; then
            index=$((index+1)); continue
        fi
        remaining=$((total-index*piece_length))
        [ "$remaining" -le "$piece_length" ] || remaining=$piece_length
        offset=0
        : > "$work/piece"
        while [ "$offset" -lt "$remaining" ]; do
            size=$((remaining-offset)); [ "$size" -le 16384 ] || size=16384
            peer_send 6 "$index" "$offset" "$size" || exit 1
            messages=0
            while :; do
                messages=$((messages+1)); [ "$messages" -le 256 ] || exit 1
                peer_message || exit 1
                [ "$type" -ne 0 ] || exit 1
                [ "$type" -eq 7 ] || continue
                [ "$length" -eq "$((size+9))" ] || exit 1
                dd if="$work/message" bs=1 skip=1 count=8 2>/dev/null > "$work/header"
                values=$(od -An -v -tu1 "$work/header" | awk '{for(i=1;i<=NF;i++) b[++n]=$i} END {
                    for(i=1;i<=8;i++) {v=v*256+b[i]; if(i==4) {printf "%.0f ",v; v=0}}; printf "%.0f",v}')
                [ "$values" = "$index $offset" ] || exit 1
                dd if="$work/message" bs=1 skip=9 2>/dev/null >> "$work/piece" || exit 1
                break
            done
            offset=$((offset+size))
        done
        actual=$(openssl dgst -sha1 "$work/piece") || exit 1
        [ "${actual##* }" = "$expected" ] || exit 1
        mv "$work/piece" "$work/pieces/$index" || exit 1
        peer_send 4 "$index" || exit 1
        index=$((index+1))
    done < "$work/hashes"
)
peer_download() {
    . "$SRC_DIR/tracker.sh"
    . "$SRC_DIR/../lib/peer-wire.sh"
    tracker_peers || return 1
    piece_length=$(cat "$work/piece-length")
    num_pieces=$(wc -l < "$work/hashes")
    [ "$piece_length" -le 4294967295 ] && [ "$num_pieces" -le 4294967295 ] || return 1
    mkdir "$work/pieces" || return 1
    while read -r host port expected_id; do
        printf 'webtorrent: contacting peer %s:%s\n' "$host" "$port" >&2
        peer_transfer || :
        index=0; : > "$work/payload"
        while [ "$index" -lt "$num_pieces" ] && [ -f "$work/pieces/$index" ]; do
            cat "$work/pieces/$index" >> "$work/payload" || return 1
            index=$((index+1))
        done
        if [ "$index" -eq "$num_pieces" ] && verify_pieces; then
            rm -rf "$work/pieces"
            return 0
        fi
    done < "$work/peers"
    return 1
}
