set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/ice/check.sh"
. "${RTC_RESET_WORKER_SOURCE-$ICE_ROOT/channel-worker.sh}"
work=$(mktemp -d /private/tmp/webtorrent-reset-default.XXXXXXXX)
channel=;channel_guard=;jobs=
clean(){
 result=$?;trap '' HUP INT TERM
 stop_children "$channel_guard" "$channel"
 exec 4>&-
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'Reset default files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
channel_tag=16909060;channel_first=1
unset CHANNEL_ASSOC_MODE CHANNEL_APP_MODE CHANNEL_INTERLEAVING CHANNEL_PARTIAL_RELIABILITY CHANNEL_DTLS_CLIENT
for mode in ${RESET_TEST_MODES-default yes no};do
 expected=1
 case $mode in default) unset CHANNEL_STREAM_RESET;;yes|no) CHANNEL_STREAM_RESET=$mode;[ "$mode" != no ]||expected=0;;*) exit 2;;esac
 root=$work/$mode;mkdir "$root"
 channel_worker_open
 printf 'init 1000\n' >&4
 spins=0
 until [ -f "$root/channel.ready" ];do
  kill -0 "$channel";spins=$((spins+1));[ "$spins" -lt 500 ];sleep .01
 done
 od -An -v -tu1 "$root/channel.out"|awk -v expected="$expected" \
  -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/sctp/packet.awk" -f test/rtc-reset-init.awk
 stop_children "$channel_guard" "$channel"
 channel=;channel_guard=;jobs=;exec 4>&-
 printf 'PASS: %s reset setting emits a valid INIT with RE-CONFIG support %s and65535 streams\n' "$mode" "$expected"
done
