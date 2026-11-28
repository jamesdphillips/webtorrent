set -eu
cd "$(dirname "$0")/..";project=$PWD
LIB_DIR=$project/lib;ICE_ROOT=${LITE_RUNTIME-$LIB_DIR/rtc};export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/ice/packet.sh"
. "$LIB_DIR/ice/reply.sh"
work=$(mktemp -d /private/tmp/webtorrent-ice-lite.XXXXXXXX)
child=;udp_pid=;udp_reader=
clean(){ result=$?;trap '' INT HUP TERM;stop_children "$child";udp_close;if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work";else printf 'Lite files: %s\n' "$work" >&2;fi;exit "$result"; }
trap clean 0
trap 'exit 143' INT HUP TERM
mkdir "$work/peer" "$work/runtime"
for file in "$ICE_ROOT/"*.sh "$ICE_ROOT/"*.awk;do ln -s "$file" "$work/runtime/${file##*/}";done
rm "$work/runtime/browser-local.sh";cp test/rtc-loopback-local.sh "$work/runtime/browser-local.sh"
ICE_ROOT=$work/runtime;export ICE_ROOT
udp_binary=$work/udp
build_datagram "$udp_binary"
"$udp_binary" resolve 127.0.0.1 0 >"$work/address"
udp_open "$work/socket" 0 "$work/address"
port=$(od -An -v -tu1 "$udp_dir/local"|awk -f "$ICE_ROOT/endpoint.awk"|cut -d: -f3)
lite_password=abcdefghijklmnopqrstuvwxyz
cat >"$work/peer/offer.sdp" <<EOF
v=0
o=- 1 1 IN IP4 127.0.0.1
s=-
t=0 0
a=ice-lite
m=application $port UDP/DTLS/SCTP webrtc-datachannel
c=IN IP4 127.0.0.1
a=ice-ufrag:lite
a=ice-pwd:$lite_password
a=mid:0
a=sctp-port:5000
a=candidate:lite 1 UDP 2130706431 127.0.0.1 $port typ host
EOF
BROWSER_DTLS=no BROWSER_CONSENT=no BROWSER_STUN_ENDPOINTS= BROWSER_ICE_TCP=no BROWSER_SIGNAL_ROLE=answer ICE_PEER_SHELL=${LITE_SHELL-dash} "${LITE_SHELL-dash}" "$ICE_ROOT/browser-peer.sh" "$work/peer" 7>&- 8<&- >"$work/peer.log" 2>&1 &child=$!
deadline=$(($(transport_now "$udp_binary")+30000));nomination=no
until [ -f "$work/peer/selected" ];do
 kill -0 "$child"
 [ "$(transport_now "$udp_binary")" -lt "$deadline" ]||exit 1
 udp_timeout 200
 code=0;udp_receive||code=$?
 case $code in 0) ;;2) continue;;*) exit 1;;esac
 ice_auth "$lite_password" <"$udp_dir/body" >"$work/accepted"
 od -An -v -tu1 "$work/accepted" >"$work/bytes"
 awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/ice/stun.awk" -f - "$work/bytes" >"$work/flags" <<'AWK'
{for(i=1;i<=NF;i++)b[++n]=$i}
END{if(!stun_layout(b,n,a))exit 1;print (a[32810]?"controlling":a[32809]?"controlled":"missing"),(a[37]?"nominated":"ordinary")}
AWK
 read -r role nominated <"$work/flags"
 printf '%s %s\n' "$role" "$nominated" >>"$work/requests"
 [ "$role" = controlling ]||{ printf 'FAIL: full answerer sent %s role to ICE-Lite offerer\n' "$role" >&2;exit 1; }
 [ "$nominated" != nominated ]||nomination=yes
 own_ufrag=$(sed -n 's/^a=ice-ufrag://p' "$work/peer/answer.sdp")
 peer_port=$(od -An -v -tu1 "$udp_dir/from"|awk -f "$ICE_ROOT/endpoint.awk"|cut -d: -f3)
 stun_reply "lite:$own_ufrag" "$lite_password" 127.0.0.1 "$peer_port" <"$udp_dir/body" >"$work/reply"
 udp_send "$udp_dir/from" "$work/reply"
done
[ "$nomination" = yes ]
: >"$work/peer/stop";wait "$child";child=
printf 'PASS: passive ICE-Lite offerer receives controlling authenticated checks and nomination from full answerer\n'
