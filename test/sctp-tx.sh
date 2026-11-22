set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
awk -f lib/core/bytes.awk -f lib/core/rto.awk -f lib/sctp/tx.awk -f test/sctp-tx.awk
printf 'PASS: SCTP retry deadlines, backoff, Karn RTT, credit, TSN wrap, and limit\n'
