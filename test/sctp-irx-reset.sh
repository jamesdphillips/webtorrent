set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
for check in reset reset-forward reset-cycle;do
    awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/message.awk \
        -f lib/sctp/idata.awk -f lib/sctp/iforward.awk \
        -f lib/sctp/rx.awk -f lib/sctp/rx-unordered.awk -f lib/sctp/reassemble.awk \
        -f lib/sctp/rx-defer.awk -f lib/sctp/sack.awk \
        -f lib/sctp/irx.awk -f lib/sctp/irx-message.awk -f lib/sctp/irx-forward.awk -f lib/sctp/irx-reset.awk \
        -f test/sctp-irx-common.awk -f test/sctp-iforward-common.awk -f "test/sctp-irx-$check.awk"
done
