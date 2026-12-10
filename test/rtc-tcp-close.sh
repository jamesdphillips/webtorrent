set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "${BROWSER_DRAIN_SOURCE-$LIB_DIR/rtc/browser-drain.sh}"
root=$(mktemp -d /private/tmp/webtorrent-tcp-close.XXXXXXXX)
trap 'rm -rf "$root"' 0
mkdir -p "$root/tcp-meta/7" "$root/tcp-meta/8" "$root/stream"
printf 'complete 1000 1000 1\n' >"$root/channel.shutdown"
printf '7\n' >"$root/dtls-connection"
: >"$root/stream/shutdown-complete"
transport_now(){ printf '1500\n'; }
udp_binary=unused
if [ "${1-}" != loop ]&&[ "${1-}" != unfinished ];then
 browser_dtls_drain;[ ! -f "$root/dtls-drained" ]
 : >"$root/tcp-meta/8/lost"
 browser_dtls_drain;[ ! -f "$root/dtls-drained" ]
 : >"$root/tcp-meta/7/lost";rm "$root/stream/shutdown-complete"
 browser_dtls_drain;[ ! -f "$root/dtls-drained" ]
 : >"$root/stream/shutdown-complete"
 browser_dtls_drain;[ -f "$root/dtls-drained" ]
 printf 'PASS: only the selected TCP EOF after completed stream shutdown ends the retransmission drain early\n'
 "${ICE_PEER_SHELL-dash}" "$0" loop
 if "${ICE_PEER_SHELL-dash}" "$0" unfinished;then exit 1;fi
 printf 'PASS: incomplete stream shutdown still rejects failed ICE paths\n'
 exit
fi
[ "${1-}" != unfinished ]||rm "$root/stream/shutdown-complete"
ICE_ROOT=$root/runtime;mkdir "$ICE_ROOT"
for file in browser-receive nomination-buffer browser-dtls browser-restart;do : >"$ICE_ROOT/$file.sh";done
BROWSER_DTLS=yes;BROWSER_CONSENT=no;CHANNEL_APP_MODE=general
jobs=;restart_state=idle;restart_previous=no
: >"$root/channel-established";: >"$root/bases"
printf 'selected\n' >"$root/selected"
nomination_buffer_open(){ :; }
nomination_flush(){ :; }
browser_restart_open(){ :; }
browser_restart_tick(){ :; }
browser_tcp_poll(){ : >"$root/tcp-meta/7/lost"; }
ice_multi_send(){ :; }
ice_event(){
 event=WAIT
 if [ "$1" = status ];then event=STATUS;token=Failed;: >"$root/stop";fi
}
. "$LIB_DIR/rtc/browser-receive-open.sh"
. "${BROWSER_LOOP_SOURCE-$LIB_DIR/rtc/browser-loop.sh}"
[ -f "$root/dtls-drained" ]
printf 'PASS: completed SCTP/stream shutdown survives selected TCP EOF and failed ICE status\n'
