peer_network_tick() {
    [ ! -f "$peer_root/abort" ] || return 1
    [ "$peer_online" = yes ] || return 0
    if [ -s "$work/closed" ];then
        [ "${peer_closing-no}" != yes ] || return 0
        peer_reply_close || :
    fi
    if [ -f "$work/failed" ] || [ -s "$work/closed" ] ||
        ! kill -0 "$client" 2>/dev/null || ! kill -0 "$reader" 2>/dev/null;then
        peer_online=no
        printf 'disconnected\n' >"$peer_root/tracker-offline"
        wss_clean
        client=;reader=
        if command -v peer_connection_lost >/dev/null 2>&1;then peer_connection_lost;fi
        return 0
    fi
    [ "${peer_closing-no}" != yes ] || return 0
    for peer_ping in 1 2 3 4;do
        if [ -f "$work/ping$peer_ping" ];then peer_emit pong "$peer_ping";rm "$work/ping$peer_ping";fi
    done
}
