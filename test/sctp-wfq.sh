set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/message.awk \
    -f lib/sctp/wfq.awk -f test/sctp-wfq.awk
