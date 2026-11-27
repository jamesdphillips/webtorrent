set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
for check in partial reclaim;do
    awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/message.awk \
        -f lib/sctp/idata.awk -f lib/sctp/rx.awk -f lib/sctp/rx-unordered.awk \
        -f lib/sctp/reassemble.awk -f lib/sctp/sack.awk \
        -f lib/sctp/irx.awk -f lib/sctp/irx-message.awk \
        -f test/sctp-irx-common.awk -f test/sctp-irx-full-common.awk \
        -f "test/sctp-irx-full-$check.awk"
done
