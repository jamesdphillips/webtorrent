set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
for check in matrix cookie;do
    awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/message.awk \
        -f lib/sctp/cookie.awk -f lib/rtc/idata-negotiate.awk \
        -f lib/rtc/association-pr.awk -f lib/rtc/association.awk \
        -f lib/rtc/passive.awk -f lib/rtc/passive-cookie.awk \
        -f test/sctp-capabilities-common.awk -f "test/sctp-capabilities-$check.awk"
done
for runner in dash /bin/sh;do "$runner" test/rtc-reset-default.sh;done
