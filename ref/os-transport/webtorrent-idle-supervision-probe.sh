set -eu
cd /Users/jamesphillips/Projects/james.phillips.pub/webtorrent-cli
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc;export LIB_DIR ICE_ROOT
. "$LIB_DIR/ice/check.sh"
. "$ICE_ROOT/channel-reset-files.sh"
work=$(mktemp -d /tmp/webtorrent-rtc-receive.XXXXXXXX)
trap 'rm -rf "$work"' 0
for check in idle;do
    mkdir "$work/$check"
    set -- -v app_directory="$work/$check"
    for codec in packet message cookie dcep rx rx-unordered reassemble sack forward-trim forward-receive idata irx irx-message iforward irx-forward irx-reset send-state send-congestion send-retry send-sack send-receipt send-message send-abandon send-forward wfq;do
        set -- "$@" -f "$LIB_DIR/sctp/$codec.awk"
    done
    for module in association-pr idata-negotiate association channel-association channel-policy channel-app-control channel-app-queue channel-app-schedule channel-app-send channel-app-inbox channel-packet;do
        set -- "$@" -f "$ICE_ROOT/$module.awk"
    done
    channel_reset_awk -f "$LIB_DIR/core/rto.awk" -f "$LIB_DIR/core/utf8.awk" "$@" \
        -f test/rtc-receive-common.awk -f /private/tmp/webtorrent-idle-supervision-probe.awk /dev/null
done
