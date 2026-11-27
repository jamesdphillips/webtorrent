set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
awk -f lib/core/bytes.awk -f lib/dtls/wire.awk -f lib/sctp/pmtu.awk -f test/dtls-wire.awk
