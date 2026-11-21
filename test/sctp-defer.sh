set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
for check in example state buffer;do
    awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/message.awk \
        -f lib/sctp/rx.awk -f lib/sctp/reassemble.awk -f lib/sctp/rx-unordered.awk \
        -f lib/sctp/rx-defer.awk -f lib/sctp/sack.awk \
        -f test/sctp-defer-common.awk -f "test/sctp-defer-$check.awk" /dev/null
done
