set -eu
here=$(CDPATH= cd -P -- "$(dirname -- "$0")"&&pwd)
[ "$#" = 1 ]&&[ -f "$here/prepared-ready" ]||exit 2
case $1 in v4-dash) runner=dash;family=4;;v6-system) runner=/bin/sh;family=6;;*) exit 2;;esac
root=$here/$1
[ -f "$here/LOCAL-RTC-APPROVED" ]||{ printf 'Local WebRTC/mDNS approval is required before launch.\n' >&2;exit 1; }
[ -s "$root/offer.sdp" ]&&[ ! -e "$root/owner-pid" ]||exit 1
"$here/verify-source"
LIB_DIR=$here/project/lib;ICE_ROOT=$LIB_DIR/rtc;export LIB_DIR ICE_ROOT
. "$LIB_DIR/core/children.sh"
worker=
clean(){ result=$?;trap '' HUP INT TERM;stop_children "$worker";printf '%s\n' "$result" >"$root/wrapper.status"; }
trap clean 0
trap 'exit 143' HUP INT TERM
unset CHANNEL_STREAM_RESET CHANNEL_INTERLEAVING CHANNEL_LOCAL_PORT CHANNEL_PEER_PORT CHANNEL_DTLS_CLIENT CHANNEL_ASSOC_MODE BROWSER_DTLS_BINARY
BROWSER_STUN_ENDPOINTS=;BROWSER_TURN_CONFIG=;BROWSER_ICE_TCP=no;BROWSER_FAMILY=$family
BROWSER_SIGNAL_ROLE=answer;BROWSER_DTLS=yes;BROWSER_CONSENT=yes;BROWSER_WAIT_START=yes
CHANNEL_APP_MODE=general;CHANNEL_WAIT_DTLS=yes;ICE_PEER_SHELL=$runner;ICE_NOMINATION_POLICY=single
export BROWSER_STUN_ENDPOINTS BROWSER_TURN_CONFIG BROWSER_ICE_TCP BROWSER_FAMILY BROWSER_SIGNAL_ROLE BROWSER_DTLS BROWSER_CONSENT BROWSER_WAIT_START CHANNEL_APP_MODE CHANNEL_WAIT_DTLS ICE_PEER_SHELL ICE_NOMINATION_POLICY
"$runner" "$ICE_ROOT/browser-peer.sh" "$root" >"$root/native.log" 2>&1 &worker=$!
printf '%s\n' "$worker" >"$root/owner-pid"
result=0;wait "$worker"||result=$?;worker=
printf '%s\n' "$result" >"$root/owner.status"
"$here/verify-source"
exit "$result"
