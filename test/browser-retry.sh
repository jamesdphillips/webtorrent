. lib/core/clock.sh
browser_tx() {
    awk -v event="$1" -v now="$(transport_now "$work/client")" \
        -v state_file="$work/tx.state" -v packet_file="$work/tx.frame" \
        -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/core/rto.awk -f lib/sctp/tx.awk -f test/browser-tx.awk "$2"
}
browser_track() {
    od -An -v -tu1 "$work/$phase" >"$work/tx.bytes"
    browser_tx track "$work/tx.bytes"
}
browser_retry() {
    action=$(browser_tx tick /dev/null)
    if [ "$action" = retry ]; then
        cat "$work/tx.frame" >&6
        transport_now "$work/client" >>"$probe_signal/retries"
        printf 'Retransmitted outstanding SCTP DATA\n'
    fi
}
