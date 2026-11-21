stream_write() {
    stream_length=$(wc -c <"$2") || return 1
    [ "$stream_length" -ge 1 ] && [ "$stream_length" -le 65552 ] || return 1
    stream_index=0;stream_blocks=$(((stream_length+4095)/4096))
    while [ "$stream_index" -lt "$stream_blocks" ];do
        dd if="$2" of="$1/tx/payload" bs=4096 skip="$stream_index" count=1 2>/dev/null || return 1
        frame_wrap "$1/tx" && cat "$1/tx/header" "$1/tx/payload" >&7 || return 1
        stream_index=$((stream_index+1))
    done
}
