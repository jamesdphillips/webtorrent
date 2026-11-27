set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
for check in partial-example partial-state-check partial-retry-check partial-forward-check forward-watermark forward-example forward-state-check forward-buffer-check unordered-example unordered-state-check;do
    awk -f lib/core/bytes.awk -f lib/core/rto.awk \
        -f lib/sctp/packet.awk -f lib/sctp/message.awk \
        -f lib/sctp/rx.awk -f lib/sctp/reassemble.awk \
        -f lib/sctp/rx-unordered.awk -f lib/sctp/sack.awk \
        -f lib/sctp/forward-trim.awk -f lib/sctp/forward-receive.awk \
        -f lib/sctp/send-state.awk -f lib/sctp/send-congestion.awk \
        -f lib/sctp/send-retry.awk -f lib/sctp/send-sack.awk \
        -f lib/sctp/send-receipt.awk -f lib/sctp/send-message.awk \
        -f lib/sctp/send-abandon.awk -f lib/sctp/send-forward.awk \
        -f "test/sctp-$check.awk" /dev/null
done
