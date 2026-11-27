set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
legacy=$(jq -r .wire_hex ref/os-transport/sctp-heartbeat-vector.json)
awk -v legacy="$legacy" -f lib/core/bytes.awk -f lib/sctp/packet.awk \
    -f lib/sctp/heartbeat.awk -f test/sctp-heartbeat.awk
