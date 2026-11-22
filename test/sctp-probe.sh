set -eu
cd "$(dirname "$0")/.."
awk -f lib/core/bytes.awk -f lib/core/rto.awk -f lib/sctp/tx.awk -f test/sctp-probe.awk /dev/null
