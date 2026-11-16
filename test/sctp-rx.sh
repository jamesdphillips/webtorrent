set -eu
cd "$(dirname "$0")/.."
LC_ALL=C
export LC_ALL
awk -f lib/bytes.awk -f lib/sctp.awk -f lib/sctp-message.awk \
    -f lib/sctp-rx.awk -f lib/sctp-reassemble.awk -f lib/sctp-rx-sack.awk \
    -f test/sctp-rx-common.awk -f test/sctp-rx.awk -f test/sctp-reassemble.awk -f test/sctp-rx-large.awk
printf 'PASS: ordered receive, fragments, duplicates, gap SACKs, wraps, bounded buffers\n'
