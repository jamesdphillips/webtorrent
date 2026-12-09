set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
work=$(mktemp -d /tmp/webtorrent-sender.XXXXXXXX)
trap 'rm -rf "$work"' 0
for check in disabled queue retry control mtu blackhole forward-budget wfq-data wfq-data-edge;do
    awk -v pmtu_probe="$work/probe" -f lib/core/bytes.awk -f lib/core/rto.awk -f lib/core/utf8.awk \
        -f lib/sctp/packet.awk -f lib/sctp/pmtu.awk -f lib/sctp/heartbeat.awk -f lib/sctp/message.awk -f lib/sctp/idata.awk \
        -f lib/sctp/rx.awk -f lib/sctp/rx-unordered.awk -f lib/sctp/reassemble.awk -f lib/sctp/rx-defer.awk \
        -f lib/sctp/sack.awk -f lib/sctp/irx.awk -f lib/sctp/irx-message.awk \
        -f lib/sctp/forward-trim.awk -f lib/sctp/forward-receive.awk \
        -f lib/sctp/send-state.awk -f lib/sctp/send-congestion.awk \
        -f lib/sctp/send-retry.awk -f lib/sctp/send-sack.awk -f lib/sctp/send-receipt.awk \
        -f lib/sctp/send-message.awk -f lib/sctp/send-abandon.awk -f lib/sctp/send-forward.awk \
        -f lib/sctp/wfq.awk -f lib/sctp/dcep.awk \
        -f lib/rtc/channel-policy.awk -f lib/rtc/channel-app-queue.awk \
        -f lib/rtc/channel-app-control.awk -f lib/rtc/channel-app-schedule.awk \
        -f lib/rtc/channel-pmtu.awk -f lib/rtc/channel-heartbeat.awk -f lib/rtc/channel-app-send.awk -f lib/rtc/channel-reset-close.awk \
        -f test/rtc-sender-common.awk -f "test/rtc-sender-$check.awk"
done
