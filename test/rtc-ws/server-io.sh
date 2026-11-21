ws_receive() {
    dd bs=1 count=2 >"$root/head" 2>/dev/null
    [ "$(wc -c <"$root/head")" -eq 2 ]
    small=$(od -An -v -tu1 "$root/head" | awk 'NF{if(NF!=2||$2<128)exit 1;print $2%128}')
    if [ "$small" -eq 126 ];then
        dd bs=1 count=2 >"$root/length" 2>/dev/null
        [ "$(wc -c <"$root/length")" -eq 2 ]
        size=$(od -An -v -tu1 "$root/length" | awk 'NF{print $1*256+$2}')
        cat "$root/length" >>"$root/head"
    else [ "$small" -lt 126 ];size=$small;fi
    [ "$size" -le 65535 ]
    dd bs=1 count="$((size+4))" >"$root/tail" 2>/dev/null
    [ "$(wc -c <"$root/tail")" -eq "$((size+4))" ]
    cat "$root/head" "$root/tail" | od -An -v -tu1 |
        awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/core/utf8.awk" -f "$WS_ROOT/state.awk" \
        -f "$WS_ROOT/receive.awk" -f "$WS_ROOT/event.awk" -f "$TEST_WS_ROOT/tracker-frame.awk"
}
ws_send_file() {
    od -An -v -tu1 "$1" | awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/core/utf8.awk" \
        -f "$WS_ROOT/state.awk" -f "$WS_ROOT/send.awk" -f "$TEST_WS_ROOT/relay-send.awk"
}
ws_upgrade() {
    cr=$(printf '\r');key=;total=0
    : >"$root/request"
    while IFS= read -r line;do
        printf '%s\n' "$line" >>"$root/request"
        total=$((total+${#line}+1));[ "$total" -lt 8192 ]
        [ "$line" != "$cr" ] || break
        case $line in 'Sec-WebSocket-Key: '*) key=${line#*: };key=${key%"$cr"};;esac
    done
    [ "${#key}" -eq 24 ]
    accept=$(printf '%s258EAFA5-E914-47DA-95CA-C5AB0DC85B11' "$key" |
        /usr/bin/openssl dgst -sha1 -binary | /usr/bin/openssl base64 -A)
    printf 'HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: %s\r\n\r\n' "$accept"
}
