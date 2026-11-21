peer_schedule_open() {
    peer_interval=120000;peer_update=0;peer_offer_epoch=0
    peer_announced=$(transport_now "$work/pipe") || return 1
}
peer_schedule_tick() {
    if [ -s "$work/update" ];then
        read -r peer_sequence peer_complete peer_incomplete peer_seconds <"$work/update" || return 0
        if [ "$peer_sequence" != "$peer_update" ];then
            peer_update=$peer_sequence
            if [ "$peer_seconds" != - ];then
                peer_interval=$(awk -v seconds="$peer_seconds" 'BEGIN{
                    if(seconds!~/^[0-9]+([.][0-9]+)?([eE][+-]?[0-9]+)?$/||seconds+0<1)exit 1
                    printf "%.0f\n",(seconds>9007199254740?9007199254740991:seconds*1000)
                }') || return 1
            fi
        fi
    fi
    peer_now=$(transport_now "$work/pipe") || return 1
    [ "$((peer_now-peer_announced))" -ge "$peer_interval" ] || return 0
    peer_emit '' || return 1
    peer_announced=$peer_now
    [ "${peer_offer_epoch-0}" -lt 2147483647 ] || return 1
    peer_offer_epoch=$((${peer_offer_epoch-0}+1))
}
peer_progress() {
    [ ! -f "$peer_root/progress" ] || {
        read -r WT_LEFT WT_DOWN WT_UP peer_extra <"$peer_root/progress" || return 1
        [ -z "$peer_extra" ] || return 1
    }
}
