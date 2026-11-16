set -eu
cd "$(dirname "$0")/.."
LC_ALL=C
export LC_ALL
awk -f lib/bytes.awk -f lib/sctp.awk -f lib/sctp-cookie.awk \
    -f lib/sctp-message.awk -f test/sctp-session.awk ref/os-transport/safari-init-ack.hex
printf 'PASS: Safari cookie, whole DATA, cumulative SACK, and malformed inputs\n'
