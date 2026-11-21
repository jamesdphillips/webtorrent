peer_tracker_close() {
    if [ -s "$work/closed" ];then
        peer_reply_close || return 1
        peer_online=no;return 0
    fi
    peer_closing=yes
    peer_emit stopped && peer_emit close || return 1
    peer_close_deadline=$(($(transport_now "$work/pipe")+10000))
    until [ -s "$work/closed" ];do
        peer_network_tick || return 1
        [ "$peer_online" = yes ] || return 1
        if [ "$(transport_now "$work/pipe")" -ge "$peer_close_deadline" ];then
            : >"$work/close-timeout";return 1
        fi
        sleep .05
    done
    [ "$(cat "$work/closed")" -eq 1000 ] || return 1
    wss_finish
}
peer_reply_close() {
    peer_closing=yes
    peer_emit close-reply '' || return 1
    peer_close_deadline=$(($(transport_now "$work/pipe")+2000))
    while kill -0 "$reader" 2>/dev/null;do
        if [ "$(transport_now "$work/pipe")" -ge "$peer_close_deadline" ];then
            : >"$work/close-peer-timeout";return 1
        fi
        sleep .025
    done
    wss_finish
}
