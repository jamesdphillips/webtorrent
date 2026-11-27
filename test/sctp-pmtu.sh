set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
for part in states bounds model;do
    awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/heartbeat.awk \
        -f lib/sctp/pmtu.awk -f test/sctp-pmtu-common.awk -f "test/sctp-pmtu-$part.awk"
done
