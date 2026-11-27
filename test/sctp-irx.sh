set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/message.awk \
    -f lib/sctp/rx.awk -f lib/sctp/rx-unordered.awk -f lib/sctp/reassemble.awk -f lib/sctp/sack.awk \
    -f lib/sctp/idata.awk -f lib/sctp/irx.awk -f lib/sctp/irx-message.awk \
    -f test/sctp-irx-common.awk -f test/sctp-irx.awk -f test/sctp-irx-capacity.awk -f test/sctp-irx-reject.awk \
    -f test/sctp-irx-budget.awk -f test/sctp-irx-full-common.awk -f test/sctp-irx-packed.awk
printf 'PASS: I-DATA shares atomic TSN receipts, gap/duplicate SACKs, bounded credit and interleaved MID/FSN delivery\n'
