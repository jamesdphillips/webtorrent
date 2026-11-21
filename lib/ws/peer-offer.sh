peer_signal_decode() {
    awk 'NR!=1||length($0)%2||length($0)<2||length($0)>131072||$0~/[^0-9a-f]/{exit 1}
        {for(i=1;i<=length($0);i+=2){v=substr($0,i,2);if(v=="00")exit 1;printf "%c",16*(index("0123456789abcdef",substr(v,1,1))-1)+index("0123456789abcdef",substr(v,2,1))-1}}
        END{if(NR!=1)exit 1}' "$1"
}
peer_offer_due() {
    [ "${WT_NATIVE_OFFERS-no}" = yes ] || return 1
    [ ! -f "$work/offered$peer_slot" ] || [ "$(cat "$work/offered$peer_slot")" != "$peer_offer_epoch" ]
}
peer_offer_answer_clear() {
    for peer_suffix in json peer id sdp;do rm -f "$work/outgoing$peer_slot.$peer_suffix";done
    rm -f "$work/outgoing$peer_slot.ready"
}
peer_offer_clear() {
    printf '%s\n' '- -' >"$work/outgoing$peer_slot.pending.next" &&
        mv "$work/outgoing$peer_slot.pending.next" "$work/outgoing$peer_slot.pending" || return 1
    peer_offer_answer_clear
    rm -f "$work/outgoing$peer_slot.offer"
}
peer_offer_publish() {
    [ ! -f "$path/release" ] || return 0
    [ -f "$path/offer-ready" ] && [ ! -f "$path/offer-announced" ] || return 0
    peer_offer_id=$(openssl rand -hex 20) || return 1
    case $peer_offer_id in *[!0-9a-f]*) return 1;;esac
    [ "${#peer_offer_id}" -eq 40 ] || return 1
    peer_offer_now=$(transport_now "$work/pipe") || return 1
    peer_offer_answer_clear
    printf '%s\n' "$peer_offer_id" >"$path/offer-id"
    od -An -v -tx1 "$path/offer.sdp" | tr -d ' \n' >"$work/outgoing$peer_slot.offer.next"
    printf '\n' >>"$work/outgoing$peer_slot.offer.next"
    mv "$work/outgoing$peer_slot.offer.next" "$work/outgoing$peer_slot.offer"
    printf '%s %s\n' "$peer_offer_id" "$peer_offer_now" >"$work/outgoing$peer_slot.pending.next"
    mv "$work/outgoing$peer_slot.pending.next" "$work/outgoing$peer_slot.pending"
    if ! peer_emit offer "$peer_slot";then peer_offer_clear;: >"$path/release";fi
    : >"$path/offer-announced"
}
peer_offer_answer() {
    [ -f "$path/offer-announced" ] && [ -s "$work/outgoing$peer_slot.ready" ] && [ ! -f "$path/answered" ] || return 0
    read -r peer_answer_id <"$work/outgoing$peer_slot.id" || return 1
    read -r peer_offer_id <"$path/offer-id" || return 1
    if [ "$peer_answer_id" != "$peer_offer_id" ];then
        : >"$path/stale-answer";peer_offer_answer_clear;return
    fi
    read -r peer_answer_peer <"$work/outgoing$peer_slot.peer" || return 1
    case $peer_answer_peer in *[!0-9a-f]*) return 1;;esac
    [ "${#peer_answer_peer}" -eq 40 ] && [ "$peer_answer_peer" != "${WT_PEER-}" ] || return 1
    peer_signal_decode "$work/outgoing$peer_slot.sdp" >"$path/answer.next" || return 1
    mv "$path/answer.next" "$path/answer.sdp"
    printf '%s\n' "$peer_answer_peer" >"$path/peer-id"
    : >"$path/remote-answer-ready";: >"$path/answered"
}
