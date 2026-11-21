. "$WS_ROOT/peer-offer.sh"
. "$WS_ROOT/peer-retire.sh"
peer_slots_open() {
    case ${WT_NATIVE_OFFERS-no} in yes|no) ;;*) return 1;;esac
    mkdir "$peer_root/peers"
    peer_serial=0;peer_offer_epoch=${peer_offer_epoch-0}
}
peer_slot_start() {
    peer_role=$1
    [ "$peer_serial" -lt 2147483647 ] || return 1
    peer_serial=$((peer_serial+1));peer_token=$peer_serial;path=$peer_root/peers/$peer_token
    mkdir "$path"
    printf '%s\n' "$peer_role" >"$path/signal-role"
    if [ "$peer_role" = answer ];then
        peer_signal_decode "$work/signal$peer_slot.sdp" >"$path/offer.sdp" || return 1
        cp "$work/signal$peer_slot.peer" "$path/peer-id"
    else
        peer_offer_clear
        printf '%s\n' "$peer_offer_epoch" >"$work/offered$peer_slot"
    fi
    peer_transport_launch
    jobs="$jobs $peer_pid";printf '%s\n' "$peer_pid" >"$path/owner"
    printf '%s\n' "$peer_token" >"$work/slot$peer_slot"
}
peer_slot_step() {
    peer_slot=$1
    case $peer_slot in 1|2|3|4) ;;*) return 1;;esac
    if [ -f "$work/slot$peer_slot" ];then
        read -r peer_token <"$work/slot$peer_slot";path=$peer_root/peers/$peer_token
        read -r peer_pid <"$path/owner"
        if [ -f "$path/owner.status" ] || ! kill -0 "$peer_pid" 2>/dev/null;then peer_slot_reap;return;fi
    elif [ "${peer_online-yes}" = yes ] && [ -f "$work/signal$peer_slot.ready" ];then
        peer_slot_start answer
    elif [ "${peer_online-yes}" = yes ] && peer_offer_due;then
        peer_slot_start offer
    else return 0;fi
    [ "${peer_online-yes}" = yes ] || return 0
    read -r peer_role <"$path/signal-role"
    if [ "$peer_role" = offer ];then
        if [ -f "$work/signal$peer_slot.ready" ] && [ ! -f "$path/answered" ] && [ ! -s "$work/outgoing$peer_slot.ready" ];then
            peer_offer_clear;: >"$path/release";return
        fi
        peer_offer_publish
        peer_offer_answer
        return
    fi
    if [ -f "$path/answer-ready" ] && [ ! -f "$path/answered" ];then
        od -An -v -tx1 "$path/answer.sdp" | tr -d ' \n' >"$work/signal$peer_slot.answer"
        printf '\n' >>"$work/signal$peer_slot.answer"
        if peer_emit answer "$peer_slot";then : >"$path/answered"
        else : >"$path/release";: >"$path/answered";fi
    fi
}
peer_slots_stop() {
    for peer_mapping in "$work"/slot[1-4];do
        [ -f "$peer_mapping" ] || continue
        read -r peer_token <"$peer_mapping"
        peer_slot=${peer_mapping##*slot};path=$peer_root/peers/$peer_token
        read -r peer_role <"$path/signal-role"
        [ "$peer_role" != offer ] || peer_offer_clear
        : >"$peer_root/peers/$peer_token/release"
    done
    while :;do
        peer_waiting=no
        for peer_mapping in "$work"/slot[1-4];do
            [ -f "$peer_mapping" ] || continue
            read -r peer_token <"$peer_mapping"
            path=$peer_root/peers/$peer_token
            read -r peer_pid <"$path/owner"
            if [ ! -f "$path/owner.status" ] && kill -0 "$peer_pid" 2>/dev/null;then peer_waiting=yes;fi
        done
        [ "$peer_waiting" = yes ] || break
        if command -v peer_network_tick >/dev/null 2>&1;then peer_network_tick || return 1;fi
        sleep .025
    done
    for peer_job in $jobs;do wait "$peer_job" || :;done
    jobs=
}
