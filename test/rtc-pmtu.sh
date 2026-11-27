set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
work=$(mktemp -d /tmp/webtorrent-rtc-pmtu.XXXXXXXX)
trap 'rm -rf "$work"' 0
awk -v pmtu_probe="$work/probe" -f lib/core/bytes.awk -f lib/sctp/packet.awk \
    -f lib/sctp/heartbeat.awk -f lib/sctp/send-state.awk -f lib/sctp/pmtu.awk \
    -f lib/rtc/channel-heartbeat.awk -f lib/rtc/channel-pmtu.awk -f test/rtc-pmtu.awk /dev/null
