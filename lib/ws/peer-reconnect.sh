peer_retry_schedule() {
    peer_retry_now=$(transport_now "$peer_root/clock") || return 1
    peer_retry_due=$((peer_retry_now+peer_retry_delay))
    peer_retry_delay=$((peer_retry_delay*2))
    [ "$peer_retry_delay" -le 30000 ] || peer_retry_delay=30000
}
peer_connection_lost() {
    [ "${peer_connecting-no}" != yes ] || return 0
    for peer_mapping in "$work"/slot[1-4];do
        [ -f "$peer_mapping" ] || continue
        read -r peer_token <"$peer_mapping" || return 1
        path=$peer_root/peers/$peer_token
        if [ ! -f "$path/answered" ];then
            : >"$path/release";: >"$path/answered"
        fi
    done
    peer_retry_schedule
}
peer_connection_copy() {
    for peer_mapping in "$peer_previous"/slot[1-4];do
        [ -f "$peer_mapping" ] || continue
        peer_slot=${peer_mapping##*slot}
        cp "$peer_mapping" "$work/slot$peer_slot" || return 1
        read -r peer_token <"$peer_mapping" || return 1
        read -r peer_role <"$peer_root/peers/$peer_token/signal-role" || return 1
        if [ "$peer_role" = answer ];then
            for peer_suffix in json peer id sdp ready;do
                [ ! -f "$peer_previous/signal$peer_slot.$peer_suffix" ] ||
                    cp "$peer_previous/signal$peer_slot.$peer_suffix" "$work/signal$peer_slot.$peer_suffix" || return 1
            done
        fi
    done
}
peer_connection_start() {
    wss_start "$work" tracker-live-read.sh "$peer_url" || return 1
    peer_online=yes;peer_closing=no
    peer_schedule_open || return 1
    peer_emit started || return 1
    peer_update_deadline=$(($(transport_now "$peer_root/clock")+20000))
    until [ -s "$work/update" ];do
        [ ! -f "$peer_root/stop" ] || return 1
        peer_network_tick || return 1
        [ "$peer_online" = yes ] || return 1
        [ "$(transport_now "$peer_root/clock")" -lt "$peer_update_deadline" ] || return 1
        sleep .05
    done
}
peer_reconnect_tick() {
    [ "$peer_online" != yes ] || return 0
    [ ! -f "$peer_root/stop" ] || return 0
    peer_retry_now=$(transport_now "$peer_root/clock") || return 1
    [ "$peer_retry_now" -ge "$peer_retry_due" ] || return 0
    [ "$peer_connection_serial" -lt 2147483647 ] || return 1
    peer_connection_serial=$((peer_connection_serial+1))
    peer_previous=$work;work=$peer_root/connection$peer_connection_serial
    mkdir "$work" || return 1
    peer_connection_copy || return 1
    peer_connecting=yes
    if peer_connection_start;then
        peer_connecting=no
        rm -rf "$peer_previous"
        peer_retry_delay=1000
        printf '%s\n' "$work" >"$peer_root/ws-root"
        printf '%s\n' "$peer_connection_serial" >"$peer_root/connection-generation"
        : >"$peer_root/tracker-ready";rm -f "$peer_root/tracker-offline"
    else
        peer_connecting=no;wss_clean;client=;reader=;peer_online=no
        rm -rf "$peer_root/last-connection";mkdir "$peer_root/last-connection"
        for peer_log in client.err reader.log;do
            [ ! -f "$work/$peer_log" ] || tail -c 4096 "$work/$peer_log" >"$peer_root/last-connection/$peer_log"
        done
        rm -rf "$work";work=$peer_previous
        peer_retry_schedule
    fi
}
