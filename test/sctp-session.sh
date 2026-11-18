set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C
export LC_ALL
awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/cookie.awk \
    -f lib/sctp/message.awk -f test/sctp-session.awk ref/os-transport/safari-init-ack.hex
printf 'PASS: Safari cookie, whole DATA, cumulative SACK, and malformed inputs\n'
