browser_step() {
    ack_after=0
    if [ "$phase" = ack ]; then
        if [ -f "$work/ack.offset" ]; then ack_after=$(cat "$work/ack.offset"); fi
        [ "$ack_after" -lt "$(wc -c <"$probe_signal/app.out")" ] || return 0
    else
        [ ! -f "$work/$phase.sent" ] || return 0
    fi
    awk -v phase="$phase" -v reply_bytes="${BROWSER_REPLY_BYTES:-4}" -v ack_after="$ack_after" \
        -v complete_file="$work/reply.complete" -v offset_file="$work/ack.offset" \
        -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/cookie.awk -f lib/sctp/message.awk \
        -f lib/sctp/rx.awk -f lib/sctp/rx-unordered.awk -f lib/sctp/reassemble.awk -f lib/sctp/sack.awk \
        -f lib/core/utf8.awk -f lib/sctp/dcep.awk -f test/browser-sctp.awk "$work/bytes" >"$work/$phase"
    [ -s "$work/$phase" ] || return 0
    case $phase in open|data) browser_track ;; esac
    if [ "$phase" = data ] && [ "${DROP_DATA_ONCE:-no}" = yes ]; then
        touch "$probe_signal/data.dropped"
        printf 'Dropped first outbound binary DATA for retry test\n'
    else
        cat "$work/$phase" >&6
    fi
    touch "$work/$phase.sent"
    if [ "$phase" = ack ] && [ -f "$work/reply.complete" ] && [ ! -f "$probe_signal/verified" ]; then
        cp "$work/reply.complete" "$probe_signal/verified"
        printf 'PASS: browser binary reply reassembled, checked, and acknowledged\n'
    fi
}
