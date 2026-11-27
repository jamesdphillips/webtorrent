set -eu
cd "$(dirname "$0")/.."
. test/tcp-owner-setup.sh
blocked_client=
cancel_clean(){
 cancel_code=$?;trap '' HUP INT TERM
 stop_children "$blocked_client";exec 8>&- 9>&-
 native_clean "$cancel_code"
}
trap cancel_clean 0
mkfifo "$native/stall.in" "$native/stall.out";exec 9<>"$native/stall.in" 8<>"$native/stall.out"
nc "$host" "$port" <"$native/stall.in" >"$native/stall.out" 8>&- 9>&- &blocked_client=$!
native_wait "$native/b1/process" "$listener";read -r passive <"$native/b1/process"
native_wait "$native/b1/ready" "$passive"
awk 'BEGIN{for(i=0;i<65535;i++)printf "%c",(i?i%256:23)}' >"$native/stall.body"
cat "$native/b1/peer.address" "$native/stall.body" >"$native/stall.packet"
limit=$(($(transport_now "$udp_binary")+15000));queued=0;index=0;seen=;since=0;blocked=no
while [ "$(transport_now "$udp_binary")" -lt "$limit" ];do
 kill -0 "$passive";kill -0 "$blocked_client"
 if [ -f "$native/b1/stream/sender" ]&&read -r sender <"$native/b1/stream/sender";then
  if [ "$sender" != "$seen" ];then seen=$sender;since=$(transport_now "$udp_binary")
  elif kill -0 "$sender" 2>/dev/null&&[ "$(transport_now "$udp_binary")" -ge "$((since+500))" ];then
   parent=$(/bin/ps -o ppid= -p "$sender"|awk 'NF{print $1;exit}')
   [ "$parent" = "$passive" ];blocked=yes;break
  fi
 fi
 if [ "$queued" -lt 512 ]&&[ ! -f "$native/b1/out/$index" ];then
  cp "$native/stall.packet" "$native/b1/out/.next";mv "$native/b1/out/.next" "$native/b1/out/$index"
  index=$(((index+1)%32));queued=$((queued+1));printf '%s\n' "$index" >"$native/b1/controller-out"
 fi
 sleep .005
done
[ "$blocked" = yes ]
printf '%s\n' "$passive" "$sender" "$blocked_client" >"$native/cancel-actors"
cancel_mode=${TCP_CANCEL_MODE-terminate};expected_code=143
case $cancel_mode in
 terminate) kill -TERM "$passive";;
 expiry)
  : >"$native/b1/consent-required"
  cp "$native/b1/peer.address" "$native/b1/consent-peer"
  printf '%s\n' "$(($(transport_now "$udp_binary")+50))" >"$native/b1/consent-next"
  mv "$native/b1/consent-next" "$native/b1/consent-until";expected_code=1;;
 *) exit 1;;
esac
native_wait "$native/b1/owner.status" "$listener"
[ "$(cat "$native/b1/owner.status")" = "$expected_code" ]
limit=$(($(transport_now "$udp_binary")+5000))
while kill -0 "$sender" 2>/dev/null;do [ "$(transport_now "$udp_binary")" -lt "$limit" ];sleep .025;done
code=0;wait "$listener"||code=$?;listener=;[ "$code" = "$expected_code" ]
stop_children "$blocked_client";blocked_client=;exec 8>&- 9>&-
"$udp_binary" listen bind /bin/sh -c : <"$native/server.address"
[ "$cancel_mode" != expiry ]||[ -f "$native/b1/consent-stopped" ]
printf 'PASS: native TCP %s blocked writer %s after %s queued frames; tracked child retired and listener port released\n' "$host" "$cancel_mode" "$queued"
