seed_connection() {
    rm -f "$work/seed.in" "$work/seed.out"
    mkfifo "$work/seed.in" "$work/seed.out" || return 1
    exec 3<>"$work/seed.out"
    nc -w 30 -l 0.0.0.0 "$listen_port" < "$work/seed.out" > "$work/seed.in" 3>&- & net=$!
    exec 4<"$work/seed.in"
    if ! peer_read 68 "$work/handshake"; then
        status=0; wait "$net" || status=$?
        net=
        exec 3>&- 4<&-
        [ "$status" -eq 0 ]
        return
    fi
    seed_exchange || :
    kill "$net" 2>/dev/null || :
    wait "$net" 2>/dev/null || :
    net=
    exec 3>&- 4<&-
}
seed_exchange() {
    dd if="$work/handshake" bs=1 count=20 2>/dev/null > "$work/protocol"
    printf '\023BitTorrent protocol' > "$work/expected-protocol"
    cmp -s "$work/protocol" "$work/expected-protocol" || return 1
    dd if="$work/handshake" bs=1 skip=28 count=20 2>/dev/null > "$work/remote-sha"
    cmp -s "$work/remote-sha" "$work/info-sha" || return 1
    { printf '\023BitTorrent protocol\000\000\000\000\000\020\000\000'
      cat "$work/info-sha" "$work/peer-id"
    } >&3
    awk -v count="$num_pieces" '
        BEGIN {
            n=int((count+7)/8)+1; for(i=3;i>=0;i--) {b[i]=n%256;n=int(n/256)}
            for(i=0;i<4;i++) printf "%c",b[i]
            printf "%c",5
            for(i=0;i<count;i+=8) printf "%c",(count-i>=8 ? 255 : 256-2^(8-(count-i)))
        }
    ' >&3
    remote_id=0; metadata_size=0; part=0
    flag=$(od -An -j25 -N1 -tu1 "$work/handshake")
    if [ "$((flag/16%2))" -eq 1 ]; then
        printf 'd1:md11:ut_metadatai1ee13:metadata_sizei%see' "$(wc -c < "$work/info" | tr -d ' ')" > "$work/extension"
        peer_extended 0 "$work/extension" || return 1
    fi
    interested=no
    while peer_read 4 "$work/length"; do
        length=$(peer_number "$work/length")
        [ "$length" -le 1048576 ] || return 1
        [ "$length" -gt 0 ] || continue
        peer_read "$length" "$work/message" || return 1
        type=$(od -An -N1 -tu1 "$work/message" | tr -d ' ')
        case $type in
            20) seed_metadata || return 1 ;;
            2) [ "$length" -eq 1 ] || return 1; interested=yes; peer_send 1 || return 1 ;;
            3) [ "$length" -eq 1 ] || return 1; interested=no; peer_send 0 || return 1 ;;
            6) [ "$interested" = yes ] && [ "$length" -eq 13 ] || return 1
               seed_block || return 1 ;;
        esac
    done
}
seed_block() {
    values=$(od -An -v -tu1 "$work/message" | awk '
        {for(i=1;i<=NF;i++) b[++n]=$i}
        END {for(i=2;i<=13;i++) {v=v*256+b[i];if((i-1)%4==0) {printf "%.0f ",v;v=0}}}')
    set -- $values
    index=$1; offset=$2; size=$3
    [ "$index" -lt "$num_pieces" ] && [ "$size" -gt 0 ] && [ "$size" -le 16384 ] || return 1
    position=$((index*piece_length+offset))
    [ "$((offset+size))" -le "$piece_length" ] && [ "$((position+size))" -le "$total" ] || return 1
    awk -v part="$index" -v offset="$offset" -v size="$size" '
        function number(n,i,b) {
            for(i=3;i>=0;i--) {b[i]=n%256;n=int(n/256)}
            for(i=0;i<4;i++) printf "%c",b[i]
        }
        BEGIN {number(size+9);printf "%c",7;number(part);number(offset)}
    ' >&3
    dd if="$work/payload" bs=1 skip="$position" count="$size" 2>/dev/null >&3 || return 1
    upload_total=$((upload_total+size))
    printf '%s\n' "$upload_total" > "$work/uploaded-next"
    mv "$work/uploaded-next" "$work/uploaded"
}
