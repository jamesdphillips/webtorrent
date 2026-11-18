peer_open() {
    rm -f "$work/peer.in" "$work/peer.out"
    mkfifo "$work/peer.in" "$work/peer.out" || return 1
    exec 3<>"$work/peer.in"
    nc -w 30 "$host" "$port" < "$work/peer.in" > "$work/peer.out" 3>&- & net=$!
    exec 4<"$work/peer.out"
}
peer_hello() {
    { printf '\023BitTorrent protocol\000\000\000\000\000'
      if [ "${1-}" = extended ]; then printf '\020'; else printf '\000'; fi
      printf '\000\000'
      cat "$work/info-sha" "$work/peer-id"
    } >&3
    peer_read 68 "$work/handshake" || return 1
    dd if="$work/handshake" bs=1 count=20 2>/dev/null > "$work/protocol"
    printf '\023BitTorrent protocol' > "$work/expected-protocol"
    cmp -s "$work/protocol" "$work/expected-protocol" || return 1
    dd if="$work/handshake" bs=1 skip=28 count=20 2>/dev/null > "$work/remote-sha"
    cmp -s "$work/remote-sha" "$work/info-sha" || return 1
    if [ "$expected_id" != - ]; then
        received_id=$(dd if="$work/handshake" bs=1 skip=48 count=20 2>/dev/null | od -An -v -tx1 | tr -d ' \n')
        [ "$received_id" = "$expected_id" ] || return 1
    fi
}
peer_extended() {
    awk -v extension="$1" -v size="$(wc -c < "$2")" 'BEGIN {
        n=size+2; for(i=3;i>=0;i--) {b[i]=n%256;n=int(n/256)}
        for(i=0;i<4;i++) printf "%c",b[i]
        printf "%c%c",20,extension
    }' >&3
    cat "$2" >&3
}
