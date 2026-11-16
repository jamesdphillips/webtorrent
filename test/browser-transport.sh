# Safari probe: supply offer.sdp, apply answer.sdp, then touch start.
[ "$#" -eq 4 ] || exit 1
probe_signal=$1 peer_ip=$2 peer_port=$3 local_ip=$4
. "$(dirname "$0")/dtls-fixture.sh"
rm -f "$probe_signal/app.out" "$probe_signal/verified" "$probe_signal/retries" "$probe_signal/data.dropped"
inside= outside= incoming= outgoing=
probe_clean() {
    for pid in "$inside" "$outside" "$incoming" "$outgoing"; do
        [ -n "$pid" ] && kill "$pid" 2>/dev/null || :
    done
    for pid in "$inside" "$outside" "$incoming" "$outgoing"; do
        [ -n "$pid" ] && wait "$pid" 2>/dev/null || :
    done
    clean
}
trap probe_clean 0
. "$(dirname "$0")/browser-signal.sh"
. "$(dirname "$0")/browser-retry.sh"
mkfifo "$work/app.in" "$work/inside.in" "$work/outside.in" "$work/from-peer" "$work/from-dtls"
exec 6<>"$work/app.in" 7<>"$work/inside.in" 8<>"$work/outside.in"
dash bin/udp-route in "$work/outside.in" "$work/send.lock" "$work/inside.in" \
    "wtlocal:$browser_ufrag" VOkJxbRl1RmTxUk/WvJxBt "$peer_ip" "$peer_port" \
    <"$work/from-peer" 6>&- 7>&- 8>&- 2>"$probe_signal/in.err" & incoming=$!
dash bin/udp-route out "$work/outside.in" "$work/send.lock" <"$work/from-dtls" \
    6>&- 7>&- 8>&- 2>"$probe_signal/out.err" & outgoing=$!
"$work/client" "$peer_ip" "$peer_port" - dtls_verify dtls_state dtls_receive - \
    0.0.0.0 "$port" <"$work/outside.in" >"$work/from-peer" 6>&- 7>&- 8>&- & outside=$!
"$work/client" 127.0.0.1 "$dtls_port" - dtls_verify dtls_state dtls_receive - \
    127.0.0.1 "$relay_port" <"$work/inside.in" >"$work/from-dtls" 6>&- 7>&- 8>&- & inside=$!
printf 'Answer ready: %s/answer.sdp\n' "$probe_signal"
tries=0
until [ -f "$probe_signal/start" ]; do
    tries=$((tries + 1)); [ "$tries" -lt 60 ] || exit 1
    sleep 1
done
"$work/client" 127.0.0.1 "$relay_port" dtls_configure dtls_verify dtls_state dtls_receive probe \
    127.0.0.1 "$dtls_port" <"$work/app.in" 3<"$work/identity.p12" 4<"$fingerprint" \
    >"$probe_signal/app.out" 6>&- 7>&- 8>&- & client=$!
awk -f lib/bytes.awk -f lib/sctp.awk -f - >&6 <<'AWK'
BEGIN { n=sctp_init(b,5000,5000,16909060,1); dtls_emit(b,n) }
AWK
tries=0
until [ -f "$probe_signal/stop" ]; do
    tries=$((tries + 1)); [ "$tries" -lt 60 ] || break
    if ! kill -0 "$client" 2>/dev/null; then
        status=0; wait "$client" || status=$?; client=
        printf 'Native exit: %s\n' "$status"
        break
    fi
    if [ -s "$probe_signal/app.out" ]; then
        od -An -v -tu1 "$probe_signal/app.out" >"$work/bytes"
        browser_tx sacks "$work/bytes"
        for phase in cookie open data ack; do
            [ ! -f "$work/$phase.sent" ] || continue
            awk -v phase="$phase" -f lib/bytes.awk -f lib/sctp.awk -f lib/sctp-cookie.awk \
                -f lib/sctp-message.awk -f lib/utf8.awk -f lib/dcep.awk \
                -f test/browser-sctp.awk "$work/bytes" >"$work/$phase"
            if [ -s "$work/$phase" ]; then
                case $phase in open|data) browser_track ;; esac
                if [ "$phase" = data ] && [ "${DROP_DATA_ONCE:-no}" = yes ]; then
                    touch "$probe_signal/data.dropped"
                    printf 'Dropped first outbound binary DATA for retry test\n'
                else
                    cat "$work/$phase" >&6
                fi
                touch "$work/$phase.sent"
                if [ "$phase" = ack ]; then
                    touch "$probe_signal/verified"
                    printf 'PASS: browser binary reply, SCTP checksum/tag, cumulative ACK sent\n'
                fi
            fi
        done
    fi
    browser_retry
    sleep 1
done
[ -f "$probe_signal/verified" ]
if [ "${DROP_DATA_ONCE:-no}" = yes ]; then
    [ -f "$probe_signal/data.dropped" ] && [ -s "$probe_signal/retries" ]
fi
