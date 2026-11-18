# A single outstanding 16 KiB request; binary bytes never enter shell variables.
peer_read() {
    dd bs=1 count="$1" <&4 > "$2" 2>/dev/null & read_child=$!
    wait "$read_child" || return 1
    read_child=
    [ "$(wc -c < "$2")" -eq "$1" ]
}
peer_number() {
    od -An -v -tu1 "$1" | awk '{ for(i=1;i<=NF;i++) n=n*256+$i } END { printf "%.0f\n",n }'
}
peer_send() {
    awk -v kind="$1" -v number="${2-0}" -v offset="${3-0}" -v size="${4-0}" '
        function u32(n, i,b) {
            for(i=3;i>=0;i--) { b[i]=n%256; n=int(n/256) }
            for(i=0;i<4;i++) printf "%c",b[i]
        }
        BEGIN {
            u32(kind==6 ? 13 : (kind==4 ? 5 : 1)); printf "%c",kind
            if(kind==6 || kind==4) u32(number)
            if(kind==6) { u32(offset); u32(size) }
        }
    ' >&3
}
peer_frame() {
    peer_read 4 "$work/length" || return 1
    length=$(peer_number "$work/length")
    [ "$length" -le 1048576 ] || return 1
    type=-1
    [ "$length" -ne 0 ] || return 0
    peer_read "$length" "$work/message" || return 1
    type=$(od -An -N1 -tu1 "$work/message" | tr -d ' ')
}
peer_message() {
    peer_frame || return 1
    case $type in
        0|1)
            [ "$length" -eq 1 ] || return 1
            if [ "$type" -eq 0 ]; then choked=yes; else choked=no; fi ;;
        4)
            [ "$length" -eq 5 ] || return 1
            dd if="$work/message" bs=1 skip=1 2>/dev/null > "$work/number"
            have=$(peer_number "$work/number")
            [ "$have" -lt "$num_pieces" ] || return 1
            printf '%s\n' "$have" >> "$work/available" ;;
        5)
            [ "$length" -eq "$(((num_pieces+7)/8+1))" ] || return 1
            od -An -v -tu1 "$work/message" | awk -v count="$num_pieces" '
                { for(i=1;i<=NF;i++) bytes[++n]=$i }
                END {
                    for(i=0;i<count;i++) if(int(bytes[2+int(i/8)]/(2^(7-i%8)))%2) print i
                    if(count%8 && bytes[n]%(2^(8-count%8))) exit 1
                }
            ' > "$work/available" || return 1
            known=yes ;;
    esac
}
