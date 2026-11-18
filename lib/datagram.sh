# Private UDP socket with framed sender addresses and native poll deadlines.
udp_open() {
    udp_dir=$1; udp_pid= udp_reader=
    case $2 in ''|*[!0-9]*|????????*) return 1 ;; esac
    [ "$2" -le 65535 ] || return 1
    mkdir -p "$udp_dir" || return 1
    if [ ! -x "$udp_binary" ]; then
        "$SRC_DIR/../bin/build-datagram" "$udp_binary" || return 1
    fi
    mkfifo "$udp_dir/in" "$udp_dir/out" || return 1
    exec 7<>"$udp_dir/in"
    "$udp_binary" "$2" < "$udp_dir/in" > "$udp_dir/out" 3>&- 4<&- 7>&- 8<&- & udp_pid=$!
    exec 8<"$udp_dir/out"
    udp_receive || return 1
    [ ! -s "$udp_dir/body" ] || return 1
    cp "$udp_dir/from" "$udp_dir/local"
}
udp_close() {
    for child in "$udp_reader" "$udp_pid"; do
        [ -n "$child" ] || continue
        kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :
    done
    udp_reader= udp_pid=
    exec 7>&- 8<&-
}
udp_read() {
    dd bs=1 count="$1" <&8 > "$2" 2>/dev/null & udp_reader=$!
    wait "$udp_reader" || return 1
    udp_reader=
    [ "$(wc -c < "$2")" -eq "$1" ]
}
udp_receive() {
    udp_read 4 "$udp_dir/size" || return 1
    udp_size=$(od -An -v -tu1 "$udp_dir/size" | awk '{for(i=1;i<=NF;i++){n+=$i*p;p*=256}} BEGIN{p=1} END{print n+0}')
    [ "$udp_size" -ne 0 ] || return 2
    [ "$udp_size" -ge 28 ] && [ "$udp_size" -le 65563 ] || return 1
    udp_read "$udp_size" "$udp_dir/packet" || return 1
    dd if="$udp_dir/packet" bs=1 count=28 2>/dev/null > "$udp_dir/from" || return 1
    dd if="$udp_dir/packet" bs=1 skip=28 2>/dev/null > "$udp_dir/body"
}
udp_send() {
    [ "$(wc -c < "$1")" -eq 28 ] || return 1
    udp_size=$((28+$(wc -c < "$2")))
    [ "$udp_size" -le 65563 ] || return 1
    { awk -v n="$udp_size" 'BEGIN{for(i=0;i<4;i++){printf "%c",n%256;n=int(n/256)}}'
      cat "$1" "$2"
    } >&7
}
udp_same_peer() {
    od -An -v -tu1 "$1" "$2" | awk '
        {for(i=1;i<=NF;i++) b[++n]=$i}
        END {
            if(n!=56 || b[2]!=b[30]) exit 1
            for(i=1;i<=28;i++) {
                if(b[2]==2 && i>8) continue
                if(b[2]==30 && i>=5 && i<=8) continue
                if(b[i]!=b[i+28]) exit 1
            }
        }'
}
udp_timeout() {
    awk -v n="$1" 'BEGIN {
        printf "%c%c%c%c",0,0,0,0
        if(n<0) n=4294967295
        for(i=0;i<4;i++){printf "%c",n%256;n=int(n/256)}
    }' >&7
}
